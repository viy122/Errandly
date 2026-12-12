<?php
declare(strict_types=1);
require_once __DIR__.'/../api/commands.php';
function modelCheck(bool $ok,string $message): void { if (!$ok) throw new RuntimeException($message); }
function modelReject(callable $fn,string $message): void { try { $fn(); } catch (ApiError $e) { return; } throw new RuntimeException($message); }
$db=db(); $db->beginTransaction();
try {
    requireDemo();
    $prefix='economy_'.bin2hex(random_bytes(8));
    $make=function(string $suffix,string $phone,bool $eligible=true) use ($db,$prefix): string {
        $id=$prefix.$suffix;
        query($db,'INSERT INTO users(id,email,password_hash,name,phone,location,bio,verified,email_verified,phone_verified,id_verified,welcome_eligible) VALUES(?,?,?,?,?,?,?,1,1,1,1,?)',[$id,$id.'@example.invalid','unused','Economy test',$phone,'Nasugbu','Rolled back',$eligible?1:0]);
        query($db,'INSERT INTO wallets(user_id,available,withdrawable) VALUES(?,1000,200)',[$id]);
        return $id;
    };
    $owner=$make('_a','09180000001'); $runner=$make('_b','09180000002',false);
    $start=(int)query($db,"SELECT awarded FROM reward_campaigns WHERE id='welcome' FOR UPDATE")->fetchColumn();
    query($db,"UPDATE reward_campaigns SET awarded=0 WHERE id='welcome'");
    grantWelcome($db,$owner); grantWelcome($db,$owner);
    modelCheck(promoBalance($db,$owner)===5.0,'Reward duplicated or missing.');
    modelCheck((int)query($db,"SELECT awarded FROM reward_campaigns WHERE id='welcome'")->fetchColumn()===1,'Retry used extra campaign slots.');
    $duplicate=$make('_dup','+639180000001'); grantWelcome($db,$duplicate);
    modelCheck(promoBalance($db,$duplicate)===0.0,'Same normalized phone received another reward.');
    $unverified=$make('_unverified','09180000003'); query($db,'UPDATE users SET phone_verified=0 WHERE id=?',[$unverified]); grantWelcome($db,$unverified);
    modelCheck(promoBalance($db,$unverified)===0.0,'Unverified identity got welcome reward.');
    grantWelcome($db,$runner); modelCheck(promoBalance($db,$runner)===0.0,'Legacy account got new-user reward.');
    query($db,"UPDATE reward_campaigns SET awarded=200 WHERE id='welcome'");
    $capped=$make('_cap','09180000004'); grantWelcome($db,$capped);
    modelCheck(promoBalance($db,$capped)===0.0,'Campaign exceeded cap.');
    modelCheck(service_fee(40)===5.0 && service_fee(50)===5.0 && service_fee(75)===7.5 && service_fee(125.55)===12.56,'Fee minimum/rounding incorrect.');
    $post=['errand'=>['id'=>$prefix.'_task','title'=>'Promo settlement test','category'=>'Purchase','description'=>'Test','pickup'=>'Store','destination'=>'Home','area'=>'Nasugbu','transport'=>'On foot','instructions'=>'Test','budget'=>50,'fee'=>100,'distance'=>350,'deadline'=>gmdate('c',time()+86400),'urgent'=>false],'method'=>'Errandly Wallet'];
    modelReject(fn()=>command($db,$owner,'post',[...$post,'quotedServiceFee'=>5,'quotedPromoDiscount'=>5]),'Stale fee quote was charged.');
    modelReject(fn()=>command($db,$owner,'post',[...$post,'quotedServiceFee'=>10,'quotedPromoDiscount'=>0]),'Changed promo quote was charged.');
    command($db,$owner,'post',[...$post,'quotedServiceFee'=>10,'quotedPromoDiscount'=>5]);
    $id=$post['errand']['id'];
    $e=query($db,'SELECT * FROM errands WHERE id=?',[$id])->fetch();
    modelCheck((float)$e['service_fee']===10.0 && (float)$e['promo_discount']===5.0,'Incorrect fee or promo allocation.');
    modelCheck((float)query($db,'SELECT available FROM wallets WHERE user_id=?',[$owner])->fetchColumn()===895.0,'Promo did not discount just the service fee.');
    modelCheck(promoBalance($db,$owner)===0.0,'Promo not consumed.');
    command($db,$owner,'post',$post); // Existing reference must not charge twice.
    command($db,$owner,'cancel',['errandId'=>$id,'reason'=>'Cancellation test']);
    modelCheck((float)query($db,'SELECT available FROM wallets WHERE user_id=?',[$owner])->fetchColumn()===1000.0,'Cancellation minted promo as wallet funds.');
    modelCheck(promoBalance($db,$owner)===5.0,'Cancellation did not restore live promo.');
    modelReject(fn()=>command($db,$owner,'cancel',['errandId'=>$id,'reason'=>'Again']),'Duplicate cancellation minted funds.');
    $post['errand']['id']=$id.'_complete'; command($db,$owner,'post',$post); $complete=$post['errand']['id'];
    command($db,$runner,'accept',['errandId'=>$complete]);
    // Existing progress/PIN/proof suites cover handoff; isolate financial settlement here.
    query($db,"UPDATE errands SET status='waiting',progress=6,handoff_verified=1,actual_cost=0 WHERE id=?",[$complete]);
    command($db,$owner,'complete',['errandId'=>$complete]);
    $w=query($db,'SELECT * FROM wallets WHERE user_id=?',[$runner])->fetch();
    modelCheck((float)$w['available']===1100.0 && (float)$w['withdrawable']===300.0,'Promo reduced runner payment or earnings eligibility.');
    modelCheck((float)query($db,"SELECT amount FROM wallet_entries WHERE errand_id=? AND type='Service Fee'",[$complete])->fetchColumn()===-5.0,'Net service fee ledger mismatched.');
    command($db,$runner,'cashOut',['coins'=>100,'phone'=>'09171234567']);
    modelCheck((float)query($db,'SELECT withdrawable FROM wallets WHERE user_id=?',[$runner])->fetchColumn()===200.0,'Cashout did not reduce earned balance.');
    command($db,$runner,'topUp',['pesos'=>100]);
    modelCheck((float)query($db,'SELECT withdrawable FROM wallets WHERE user_id=?',[$runner])->fetchColumn()===200.0,'Topup increased earned balance.');
    modelReject(fn()=>command($db,$runner,'cashOut',['coins'=>201,'phone'=>'09171234567']),'Spent topup through cashout.');
    modelReject(fn()=>command($db,$runner,'cashOut',['coins'=>99,'phone'=>'09171234567']),'Minimum cashout bypassed.');
    modelReject(fn()=>command($db,$runner,'topUp',['pesos'=>50]),'Minimum topup bypassed.');
    // Spending earned funds must reduce withdrawability; refund restores exactly that source.
    query($db,'UPDATE wallets SET available=200,withdrawable=200 WHERE user_id=?',[$owner]);
    $post['errand']['id']=$id.'_earned'; command($db,$owner,'post',$post);
    modelCheck((float)query($db,'SELECT withdrawable FROM wallets WHERE user_id=?',[$owner])->fetchColumn()===90.0,'Spent earnings remain withdrawable.');
    command($db,$owner,'cancel',['errandId'=>$post['errand']['id'],'reason'=>'Restore source']);
    modelCheck((float)query($db,'SELECT withdrawable FROM wallets WHERE user_id=?',[$owner])->fetchColumn()===200.0,'Refund lost earned source.');
    query($db,'UPDATE welcome_claims SET remaining=5,expires_at=DATE_ADD(UTC_TIMESTAMP(),INTERVAL 1 DAY) WHERE user_id=?',[$owner]);
    $post['errand']['id']=$id.'_expires_after_use'; command($db,$owner,'post',$post);
    query($db,'UPDATE welcome_claims SET expires_at=DATE_SUB(UTC_TIMESTAMP(),INTERVAL 1 DAY) WHERE user_id=?',[$owner]);
    command($db,$owner,'cancel',['errandId'=>$post['errand']['id'],'reason'=>'Expired after use']);
    modelCheck((float)query($db,'SELECT remaining FROM welcome_claims WHERE user_id=?',[$owner])->fetchColumn()===0.0,'Cancellation revived expired spent promo.');
    query($db,'UPDATE welcome_claims SET remaining=5,expires_at=DATE_SUB(UTC_TIMESTAMP(),INTERVAL 1 DAY) WHERE user_id=?',[$owner]);
    $post['errand']['id']=$id.'_expired'; command($db,$owner,'post',$post);
    modelCheck((float)query($db,'SELECT promo_discount FROM errands WHERE id=?',[$post['errand']['id']])->fetchColumn()===0.0,'Expired credits applied.');
    command($db,$owner,'cancel',['errandId'=>$post['errand']['id'],'reason'=>'Expiry test']);
    modelCheck(promoBalance($db,$owner)===0.0,'Expired promo was revived.');
    $db->rollBack();
    echo "PASS: 1:1 conversion, fees, unique verified welcome rewards, campaign cap, expiry, promo/refund isolation, full runner payout, earned-only cashout and minimums. Fixtures rolled back.\n";
} catch(Throwable $e) { if ($db->inTransaction()) $db->rollBack(); fwrite(STDERR,$e->getMessage()."\n"); exit(1); }
