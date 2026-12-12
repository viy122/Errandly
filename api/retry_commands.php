<?php
declare(strict_types=1);
require_once __DIR__ . '/commands.php';

// Receipt and mutation commit in the endpoint's same database transaction.
function retrySafeCommand(PDO $db, string $user, string $action, array $data, array $files = []): void {
    if (!isset($data['requestId'])) { command($db,$user,$action,$data,$files); return; }
    $requestId = textField($data,'requestId',64);
    if (!preg_match('/^[a-f0-9]{32}$/D',$requestId)) fail('Invalid request reference.');
    unset($data['requestId']);
    $fileHashes = [];
    foreach ($files as $key=>$file) $fileHashes[$key] = hash('sha256',serialize($file));
    $fingerprint = hash('sha256',serialize([$action,$data,$fileHashes]));
    query($db,'INSERT IGNORE INTO request_receipts(user_id,request_id,fingerprint) VALUES(?,?,?)',[$user,$requestId,$fingerprint]);
    $receipt = query($db,'SELECT * FROM request_receipts WHERE user_id=? AND request_id=? FOR UPDATE',[$user,$requestId])->fetch();
    if (!hash_equals($receipt['fingerprint'],$fingerprint)) fail('This request reference was already used for a different action.',409);
    if ($receipt['completed']) {
        if ($receipt['error_status']) throw new ApiError($receipt['error_message'],(int)$receipt['error_status'],true);
        return;
    }
    try {
        command($db,$user,$action,$data,$files);
    } catch (ApiError $error) {
        // Replaying a lost PIN error must not consume another attempt.
        if ($error->persist) query($db,'UPDATE request_receipts SET completed=1,error_status=?,error_message=? WHERE user_id=? AND request_id=?',[$error->status,$error->getMessage(),$user,$requestId]);
        throw $error;
    }
    query($db,'UPDATE request_receipts SET completed=1 WHERE user_id=? AND request_id=?',[$user,$requestId]);
}
