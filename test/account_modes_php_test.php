<?php
declare(strict_types=1);
require_once __DIR__.'/../api/commands.php';

function modeCheck(bool $value, string $message): void {
    if (!$value) throw new RuntimeException($message);
}
function modeReject(callable $action, string $message): void {
    try { $action(); } catch (ApiError $error) { return; }
    throw new RuntimeException($message);
}

$db = db();
$db->beginTransaction();
try {
    $prefix = 'modes_'.bin2hex(random_bytes(8));
    $make = function(string $suffix, bool $verified) use ($db, $prefix): string {
        $id = $prefix.$suffix;
        query($db, 'INSERT INTO users(id,email,password_hash,name,phone,location,bio,verified,email_verified,phone_verified,id_verified) VALUES(?,?,?,?,?,?,?,?,?,?,?)',
            [$id,$id.'@example.invalid','unused','Mode integration fixture','09170000001','Test city','Rolled back',$verified?1:0,$verified?1:0,$verified?1:0,$verified?1:0]);
        query($db, 'INSERT INTO wallets(user_id,available) VALUES(?,1000)', [$id]);
        return $id;
    };
    $actor = $make('_actor', true);
    $other = $make('_other', true);
    $unverified = $make('_unverified', false);
    $draft = fn(string $id): array => ['errand'=>[
        'id'=>$id,'title'=>'Account modes integration','category'=>'Delivery',
        'description'=>'Mode permissions test','pickup'=>'Public pickup','destination'=>'Public dropoff',
        'area'=>'Test city','transport'=>'On foot','instructions'=>'Test only',
        'budget'=>0,'fee'=>20,'distance'=>1000,'deadline'=>gmdate('c',time()+86400),'urgent'=>false,
    ],'method'=>'Errandly Wallet'];
    $ownId = $prefix.'_own';
    $otherId = $prefix.'_other_task';
    command($db, $actor, 'post', [...$draft($ownId), 'mode'=>'requester']);
    command($db, $other, 'post', $draft($otherId));
    $balance = (float)query($db, 'SELECT available FROM wallets WHERE user_id=?', [$actor])->fetchColumn();
    $entries = (int)query($db, 'SELECT COUNT(*) FROM wallet_entries WHERE user_id=?', [$actor])->fetchColumn();
    // The same authenticated identity posts and accepts. No account role is created.
    command($db, $actor, 'accept', ['errandId'=>$otherId,'mode'=>'requester']);
    modeCheck(query($db,'SELECT owner_id FROM errands WHERE id=?',[$ownId])->fetchColumn()===$actor, 'Posting identity changed.');
    modeCheck(query($db,'SELECT runner_id FROM errands WHERE id=?',[$otherId])->fetchColumn()===$actor, 'Accepted job used another identity.');
    modeCheck((int)query($db,'SELECT COUNT(*) FROM wallets WHERE user_id=?',[$actor])->fetchColumn()===1, 'A second wallet was created.');
    modeCheck((float)query($db,'SELECT available FROM wallets WHERE user_id=?',[$actor])->fetchColumn()===$balance, 'Accepting or changing UI mode moved funds.');
    modeCheck((int)query($db,'SELECT COUNT(*) FROM wallet_entries WHERE user_id=?',[$actor])->fetchColumn()===$entries, 'UI mode changed the ledger.');
    modeReject(fn()=>command($db,$actor,'accept',['errandId'=>$ownId,'mode'=>'runner']), 'UI mode bypassed self-accept prevention.');
    modeReject(fn()=>command($db,$unverified,'post',[...$draft($prefix.'_invalid'),'mode'=>'requester','verified'=>true]), 'UI fields bypassed posting verification.');
    modeReject(fn()=>command($db,$unverified,'accept',['errandId'=>$ownId,'mode'=>'runner','verified'=>true]), 'UI fields bypassed accepting verification.');
    modeReject(fn()=>command($db,$other,'advance',['errandId'=>$otherId,'mode'=>'runner']), 'UI mode authorized an unrelated runner action.');
    modeCheck(!isSupportUser($actor), 'A UI mode granted administrative access.');
    $identity = snapshot($db,$actor);
    modeCheck($identity['currentId']===$actor, 'Snapshot changed the authenticated identity.');
    echo "PASS: one identity can post and accept; one wallet/ledger is preserved; UI mode cannot bypass verification, ownership, runner assignment or support permissions. Test records rolled back.\n";
} finally {
    $db->rollBack();
}
