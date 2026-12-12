<?php
declare(strict_types=1);
if (PHP_SAPI !== 'cli') { http_response_code(404); exit; }
require_once __DIR__ . '/../api/commands.php';
function flowCheck(bool $ok, string $message): void { if (!$ok) throw new RuntimeException($message); }
function apiCall(string $action, array $data = [], ?string $token = null, array $files = [], int $expected = 200): array {
    $curl = curl_init('http://127.0.0.1/errandly/api/index.php');
    $headers = $token ? ['Authorization: Bearer '.$token] : [];
    if ($files) { $payload = ['action'=>$action,...$data,...$files]; }
    else { $headers[] = 'Content-Type: application/json'; $payload = json_encode(['action'=>$action,...$data],JSON_THROW_ON_ERROR); }
    curl_setopt_array($curl,[CURLOPT_POST=>true,CURLOPT_POSTFIELDS=>$payload,CURLOPT_HTTPHEADER=>$headers,CURLOPT_RETURNTRANSFER=>true,CURLOPT_TIMEOUT=>20]);
    $raw = curl_exec($curl);
    $status = curl_getinfo($curl,CURLINFO_HTTP_CODE);
    if ($raw === false) throw new RuntimeException(curl_error($curl));
    curl_close($curl);
    $result = json_decode($raw,true,512,JSON_THROW_ON_ERROR);
    flowCheck($status===$expected,"$action returned $status: ".($result['error']??'Unexpected response'));
    return $result;
}
$db = db();
requireDemo();
$suffix = bin2hex(random_bytes(8));
$owner = 'flow_owner_'.$suffix; $runner = 'flow_runner_'.$suffix;
$ids = [$owner,$runner]; $task = 'flow_task_'.$suffix;
$photo = tempnam(sys_get_temp_dir(),'errandly_flow_');
$password = bin2hex(random_bytes(16));
$tokens = [];
$registeredEmail=$task.'_signup@example.invalid';
$registeredId=null;
try {
    apiCall('state',[],null,[],401);
    $signup=['profile'=>['id'=>'untrusted-client-id','name'=>'Disposable signup audit','email'=>$registeredEmail,'phone'=>'09170000009','location'=>'Nasugbu','bio'=>'Temporary signup test','photo'=>false],'password'=>$password];
    $registered=apiCall('register',$signup);
    $registeredId=$registered['state']['currentId'];
    flowCheck($registeredId!=='untrusted-client-id' && str_starts_with($registeredId,'u'),'Registration did not create a server-owned identity.');
    flowCheck((float)$registered['state']['wallet']['available']===0.0,'Registration granted spendable money.');
    $registeredProfile=array_values(array_filter($registered['state']['users'],fn($u)=>$u['id']===$registeredId))[0];
    flowCheck(!$registeredProfile['verified'],'New account bypassed verification.');
    apiCall('register',$signup,null,[],409);
    $badSignup=$signup; $badSignup['password']='123';
    apiCall('register',$badSignup,null,[],422);
    apiCall('login',['email'=>$registeredEmail,'password'=>'wrong-password'],null,[],401);
    $signedIn=apiCall('login',['email'=>$registeredEmail,'password'=>$password]);
    flowCheck($signedIn['state']['currentId']===$registeredId,'Newly registered account could not log in.');
    apiCall('post',[],$signedIn['token'],[],403);
    foreach ($ids as $id) {
        query($db,'INSERT INTO users(id,email,password_hash,name,phone,location,bio,verified) VALUES(?,?,?,?,?,?,?,1)',[$id,$id.'@example.invalid',password_hash($password,PASSWORD_DEFAULT),'Disposable flow test','09170000000','Nasugbu','Local automated test']);
        query($db,'INSERT INTO wallets(user_id,available) VALUES(?,1000)',[$id]);
    }
    foreach ($ids as $id) $tokens[$id] = apiCall('login',['email'=>$id.'@example.invalid','password'=>$password])['token'];
    $a = $tokens[$owner]; $b = $tokens[$runner];
    flowCheck($a!==$b,'Accounts shared a token.');
    flowCheck(apiCall('state',[],$a)['state']['currentId']===$owner,'Requester session not restored.');
    flowCheck(apiCall('state',[],$b)['state']['currentId']===$runner,'Runner session not restored.');
    $findProfile = fn(array $state,string $id) => array_values(array_filter($state['users'],fn($u)=>$u['id']===$id))[0];
    $profile=$findProfile(apiCall('state',[],$a)['state'],$owner);
    $profile['name']='Updated disposable requester';
    $profile['bio']='Profile save audit';
    $profile['phonePrivacy']='Friends Only';
    apiCall('profile',['profile'=>$profile],$a);
    $savedProfile=$findProfile(apiCall('state',[],$a)['state'],$owner);
    flowCheck($savedProfile['name']===$profile['name'] && $savedProfile['phonePrivacy']==='Friends Only','Profile changes did not persist.');
    flowCheck($findProfile(apiCall('state',[],$b)['state'],$owner)['phone']==='','Private phone leaked to another account.');
    $rejectedProfile=$profile; $rejectedProfile['email']=$runner.'@example.invalid'; $rejectedProfile['name']='Do not persist';
    apiCall('profile',['profile'=>$rejectedProfile],$a,[],409);
    flowCheck($findProfile(apiCall('state',[],$a)['state'],$owner)['name']===$profile['name'],'Rejected profile changes were saved.');
    $post = ['requestId'=>bin2hex(random_bytes(16)),'errand'=>['id'=>$task,'title'=>'Disposable HTTP flow test','category'=>'Delivery','description'=>'Local test only','pickup'=>'Nasugbu','destination'=>'Nasugbu','area'=>'Nasugbu, Batangas','transport'=>'On foot','instructions'=>'Test','budget'=>50,'fee'=>40,'distance'=>350,'deadline'=>gmdate('c',time()+86400),'urgent'=>false],'method'=>'Errandly Wallet'];
    apiCall('post',$post,$a);
    apiCall('post',$post,$a); // Server committed but caller retries the same request.
    $find = fn(array $state) => array_values(array_filter($state['errands'],fn($e)=>$e['id']===$task))[0] ?? null;
    flowCheck($find(apiCall('state',[],$b)['state'])['status']==='posted','Runner cannot see requester listing.');
    apiCall('accept',['errandId'=>$task],$b);
    apiCall('send',['errandId'=>$task,'text'=>'Requester test message'],$a);
    $runnerState = apiCall('send',['errandId'=>$task,'text'=>'Runner test reply'],$b)['state'];
    flowCheck(count(array_filter($runnerState['messages'],fn($m)=>$m['errandId']===$task))===2,'Chat did not sync across sessions.');
    apiCall('advance',['errandId'=>$task],$b);
    apiCall('advance',['errandId'=>$task],$b);
    file_put_contents($photo,base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aR1kAAAAASUVORK5CYII='));
    apiCall('proof',['errandId'=>$task,'cost'=>'45'],$b,['receipt'=>new CURLFile($photo,'image/png','receipt.png'),'item'=>new CURLFile($photo,'image/png','item.png')]);
    for ($i=0;$i<3;$i++) apiCall('advance',['errandId'=>$task],$b);
    apiCall('deliveryProof',['errandId'=>$task],$b,['delivery'=>new CURLFile($photo,'image/png','delivery.png')]);
    $ownerTask = $find(apiCall('state',[],$a)['state']);
    flowCheck(count($ownerTask['proofFiles'])===3,'Requester did not receive proof images.');
    $fileId=$ownerTask['proofFiles'][0]['id'];
    $fetchProof=function(?string $token,int $expected) use ($fileId,$photo): void {
        $curl=curl_init('http://127.0.0.1/errandly/api/index.php?action=proofFile&id='.rawurlencode($fileId));
        curl_setopt_array($curl,[CURLOPT_HTTPHEADER=>$token ? ['Authorization: Bearer '.$token] : [],CURLOPT_RETURNTRANSFER=>true,CURLOPT_TIMEOUT=>20]);
        $bytes=curl_exec($curl); $status=curl_getinfo($curl,CURLINFO_HTTP_CODE); $type=curl_getinfo($curl,CURLINFO_CONTENT_TYPE);
        curl_close($curl);
        flowCheck($status===$expected,'Private proof endpoint returned the wrong permission status.');
        if ($expected===200) {
            flowCheck(str_starts_with((string)$type,'image/png'),'Proof download did not return an image.');
            flowCheck(hash('sha256',(string)$bytes)===hash_file('sha256',$photo),'Saved proof bytes changed after upload.');
        }
    };
    $fetchProof($a,200); $fetchProof($b,200); $fetchProof($signedIn['token'],404); $fetchProof(null,401);

    flowCheck($find(apiCall('state',[],$b)['state'])['pin']===null,'Requester PIN leaked to runner.');
    $wrong = $ownerTask['pin']==='000000' ? '000001' : '000000';
    $pinAttempt = ['requestId'=>bin2hex(random_bytes(16)),'errandId'=>$task,'pin'=>$wrong];
    apiCall('pin',$pinAttempt,$b,[],422);
    apiCall('pin',$pinAttempt,$b,[],422);
    flowCheck((int)query($db,'SELECT pin_attempts FROM errands WHERE id=?',[$task])->fetchColumn()===1,'Lost PIN error counted twice.');
    apiCall('pin',['errandId'=>$task,'pin'=>$ownerTask['pin']],$b);
    $complete = ['requestId'=>bin2hex(random_bytes(16)),'errandId'=>$task];
    apiCall('complete',$complete,$a);
    apiCall('complete',$complete,$a);
    flowCheck((float)apiCall('state',[],$b)['state']['wallet']['available']===1040.0,'Runner received duplicate or incorrect payment.');
    flowCheck((float)apiCall('state',[],$a)['state']['wallet']['available']===955.0,'Requester charged twice.');
    $cancelTask = $task.'_cancel';
    $post['requestId']=bin2hex(random_bytes(16)); $post['errand']['id']=$cancelTask;
    apiCall('post',$post,$a);
    $cancel = ['requestId'=>bin2hex(random_bytes(16)),'errandId'=>$cancelTask,'reason'=>'Disposable cancellation test'];
    apiCall('cancel',$cancel,$a); apiCall('cancel',$cancel,$a);
    flowCheck((float)apiCall('state',[],$a)['state']['wallet']['available']===955.0,'Cancellation refund applied incorrectly.');
    apiCall('logout',[],$a);
    apiCall('state',[],$a,[],401);
    flowCheck(apiCall('state',[],$b)['state']['currentId']===$runner,'Requester logout interrupted runner session.');
    query($db,'UPDATE sessions SET expires_at=DATE_SUB(UTC_TIMESTAMP(),INTERVAL 1 SECOND) WHERE token_hash=?',[hash('sha256',$b)]);
    apiCall('state',[],$b,[],401);
    echo "PASS: registration/duplicate rejection/login/verification gating, two independent HTTP logins, profile persistence/rejection/privacy, restore, posting, chat, actual proof uploads/private downloads, PIN privacy, completion, retry protection, cancellation refund, logout and expiry.\n";
} catch (Throwable $e) {
    fwrite(STDERR,$e->getMessage()."\n"); $failed=true;
} finally {
    // Delete only this run's uniquely named, disposable fixtures.
    $db->beginTransaction();
    foreach (['messages','reviews','reports','saved_errands','notifications','wallet_entries'] as $table) query($db,"DELETE FROM `$table` WHERE errand_id IN (?,?)",[$task,$task.'_cancel']);
    query($db,'DELETE FROM errands WHERE owner_id IN (?,?)',$ids);
    foreach (['notifications','wallet_entries','wallets'] as $table) query($db,"DELETE FROM `$table` WHERE user_id IN (?,?)",$ids);
    query($db,'DELETE FROM users WHERE id IN (?,?)',$ids);
    // The third actor is an unverified registration fixture; it never receives promo/ledger entries.
    $signupId=query($db,'SELECT id FROM users WHERE email=?',[$registeredEmail])->fetchColumn();
    if ($signupId) {
        query($db,'DELETE FROM wallets WHERE user_id=?',[$signupId]);
        query($db,'DELETE FROM users WHERE id=?',[$signupId]);
    }
    $db->commit();
    if (is_file($photo)) unlink($photo);
    echo "Disposable accounts, errands and test records cleaned up.\n";
}
exit(isset($failed)?1:0);
