<?php
declare(strict_types=1);
putenv('ERRANDLY_DEMO=0');
require_once __DIR__.'/../api/presentation_seed.php';
require_once __DIR__.'/../api/migrations.php';

function verifySeed(bool $condition, string $message): void {
    if (!$condition) throw new RuntimeException($message);
}
$server = db(false);
$fixtureName = 'errandly_presentation_'.bin2hex(random_bytes(6));
$created = false;
try {
    $server->exec('CREATE DATABASE `'.$fixtureName.'` CHARACTER SET utf8mb4');
    $created = true;
    $server->exec('USE `'.$fixtureName.'`');
    foreach (explode(';',file_get_contents(__DIR__.'/../api/schema.sql')) as $sql) {
        if (trim($sql) !== '') $server->exec($sql);
    }
    migratePurchaseCurrency($server);
    $accounts = [];
    foreach (['mia','nico','bea','leo'] as $key) {
        $accounts[$key] = ['hash'=>password_hash(bin2hex(random_bytes(16)),PASSWORD_BCRYPT)];
    }
    $manifest = json_encode($accounts,JSON_THROW_ON_ERROR);
    query($server,'INSERT INTO users(id,email,password_hash,name,phone,location,bio) VALUES(?,?,?,?,?,?,?)',
        ['unrelated','unrelated@example.invalid','unused','Unrelated test','000','Test','Test']);
    try {
        seedPresentation($server,$manifest);
        throw new RuntimeException('Unexpected seed into a nonempty database.');
    } catch (RuntimeException $error) {
        verifySeed(str_contains($error->getMessage(),'unrelated accounts'),'Nonempty database was not protected.');
    }
    query($server,'DELETE FROM users WHERE id=?',['unrelated']); // Own disposable fixture only.
    verifySeed(seedPresentation($server,$manifest),'First initialization did not seed.');
    verifySeed((int)query($server,'SELECT COUNT(*) FROM users')->fetchColumn() === 4,'Wrong account count.');
    verifySeed((int)query($server,'SELECT COUNT(*) FROM errands WHERE budget=0 AND budget_currency=?',['PHP'])->fetchColumn() === 8,'Wrong prepaid errand count.');
    verifySeed((int)query($server,'SELECT COUNT(*) FROM users WHERE verified AND email_verified AND phone_verified AND id_verified')->fetchColumn() === 4,'Fixture verification flags are inconsistent.');
    foreach (query($server,'SELECT user_id,available FROM wallets')->fetchAll() as $wallet) {
        $ledger = (float)query($server,'SELECT SUM(amount) FROM wallet_entries WHERE user_id=? AND currency=?',[$wallet['user_id'],'CY'])->fetchColumn();
        verifySeed(abs((float)$wallet['available']-$ledger)<0.001,'Wallet and ledger differ.');
    }
    // Exercise an actual prepaid handoff with the hosted simulation flag disabled.
    $server->beginTransaction();
    command($server,'presentation_nico','accept',['errandId'=>'presentation_errand_1']);
    for ($step=1;$step<=5;$step++) command($server,'presentation_nico','advance',['errandId'=>'presentation_errand_1']);
    $pin = query($server,'SELECT completion_pin FROM errands WHERE id=?',['presentation_errand_1'])->fetchColumn();
    command($server,'presentation_nico','pin',['errandId'=>'presentation_errand_1','pin'=>$pin]);
    command($server,'presentation_mia','complete',['errandId'=>'presentation_errand_1']);
    $server->commit();
    verifySeed((float)query($server,'SELECT total_earnings FROM wallets WHERE user_id=?',['presentation_nico'])->fetchColumn() === 40.0,'Runner payment was not released.');
    $newHash = password_hash('replacement-private-test-password',PASSWORD_BCRYPT);
    query($server,'UPDATE users SET password_hash=? WHERE id=?',[$newHash,'presentation_mia']);
    $balanceBefore = query($server,'SELECT available FROM wallets WHERE user_id=?',['presentation_nico'])->fetchColumn();
    verifySeed(!seedPresentation($server,$manifest),'Repeated startup seeded again.');
    verifySeed(query($server,'SELECT password_hash FROM users WHERE id=?',['presentation_mia'])->fetchColumn() === $newHash,'Startup replaced a changed password.');
    verifySeed(query($server,'SELECT available FROM wallets WHERE user_id=?',['presentation_nico'])->fetchColumn() === $balanceBefore,'Startup reset a wallet.');
    verifySeed(query($server,'SELECT status FROM errands WHERE id=?',['presentation_errand_1'])->fetchColumn() === 'completed','Startup reset an errand.');
    echo "PASS: explicit presentation seed protects existing data, balances match ledger, prepaid workflow works with simulations disabled, and restarts preserve changes.\n";
} finally {
    if ($server->inTransaction()) $server->rollBack();
    if ($created) $server->exec('DROP DATABASE `'.$fixtureName.'`');
}
