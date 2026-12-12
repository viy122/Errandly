<?php
declare(strict_types=1);
if (PHP_SAPI !== 'cli') { http_response_code(404); exit; }
require_once __DIR__ . '/../api/retry_commands.php';
function retryCheck(bool $ok, string $message): void { if (!$ok) throw new RuntimeException($message); }
$db = db();
$db->beginTransaction();
try {
    requireDemo();
    $before = (float)query($db,"SELECT available FROM wallets WHERE user_id='ben'")->fetchColumn();
    $key = bin2hex(random_bytes(16));
    $payload = ['requestId'=>$key,'pesos'=>100];
    retrySafeCommand($db,'ben','topUp',$payload);
    $after = (float)query($db,"SELECT available FROM wallets WHERE user_id='ben'")->fetchColumn();
    retrySafeCommand($db,'ben','topUp',$payload);
    retryCheck($after===$before+100,'Initial top-up incorrect.');
    retryCheck((float)query($db,"SELECT available FROM wallets WHERE user_id='ben'")->fetchColumn()===$after,'Lost-response retry duplicated top-up.');
    try { retrySafeCommand($db,'ben','topUp',['requestId'=>$key,'pesos'=>200]); throw new RuntimeException('Changed payload accepted.'); }
    catch (ApiError $e) { retryCheck($e->status===409,'Wrong conflict status.'); }
    retrySafeCommand($db,'anna','topUp',$payload);
    retryCheck((int)query($db,'SELECT COUNT(*) FROM request_receipts WHERE request_id=?',[$key])->fetchColumn()===2,'Accounts did not have independent request references.');
    $id = 'retry_' . bin2hex(random_bytes(8));
    command($db,'anna','post',['errand'=>['id'=>$id,'title'=>'Retry test','category'=>'Delivery','description'=>'Rolled back','pickup'=>'Nasugbu','destination'=>'Nasugbu','area'=>'Nasugbu, Batangas','transport'=>'On foot','instructions'=>'Test','budget'=>0,'fee'=>40,'distance'=>350,'deadline'=>gmdate('c',time()+86400),'urgent'=>false],'method'=>'GCash Simulation']);
    command($db,'ben','accept',['errandId'=>$id]);
    $advance = ['requestId'=>bin2hex(random_bytes(16)),'errandId'=>$id];
    retrySafeCommand($db,'ben','advance',$advance);
    $progress = query($db,'SELECT progress FROM errands WHERE id=?',[$id])->fetchColumn();
    retrySafeCommand($db,'ben','advance',$advance);
    retryCheck(query($db,'SELECT progress FROM errands WHERE id=?',[$id])->fetchColumn()===$progress,'Retry advanced task twice.');
    $message = ['requestId'=>bin2hex(random_bytes(16)),'errandId'=>$id,'text'=>'One message'];
    retrySafeCommand($db,'ben','send',$message);
    retrySafeCommand($db,'ben','send',$message);
    retryCheck(count(array_filter(snapshot($db,'anna')['messages'],fn($m)=>$m['errandId']===$id))===1,'Retry duplicated chat.');
    $db->rollBack();
    echo "PASS: top-up, progress and chat retries apply once; changed payload rejected; accounts isolated. Test data rolled back.\n";
} catch (Throwable $e) {
    if ($db->inTransaction()) $db->rollBack();
    fwrite(STDERR,$e->getMessage()."\n"); exit(1);
}
