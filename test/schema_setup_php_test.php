<?php
declare(strict_types=1);
require_once __DIR__ . '/../api/bootstrap.php';

$server = db(false);
$fixtureName = 'errandly_setup_' . bin2hex(random_bytes(6));
$created = false;
try {
    $server->exec('CREATE DATABASE `' . $fixtureName . '` CHARACTER SET utf8mb4');
    $created = true;
    $runSetup = static function() use ($fixtureName): void {
        $environment = getenv();
        $environment['ERRANDLY_DB_DATABASE'] = $fixtureName;
        $process = proc_open([PHP_BINARY, __DIR__ . '/../api/setup.php', '--existing-database'],
            [0=>['pipe','r'], 1=>['pipe','w'], 2=>['pipe','w']], $pipes, null, $environment);
        if (!is_resource($process)) throw new RuntimeException('Could not run the schema initializer.');
        fclose($pipes[0]);
        $output = stream_get_contents($pipes[1]); fclose($pipes[1]);
        $error = stream_get_contents($pipes[2]); fclose($pipes[2]);
        if (proc_close($process) !== 0) throw new RuntimeException('Schema setup failed: ' . $error);
        if (!str_contains($output, 'Existing records were preserved.')) throw new RuntimeException('Schema setup did not finish.');
    };
    $runSetup();
    $server->exec('USE `' . $fixtureName . '`');
    query($server,'INSERT INTO users(id,email,password_hash,name,phone,location,bio,verified) VALUES(?,?,?,?,?,?,?,1)',
        ['preserve','preserve@example.invalid','unused','Preserve fixture','09170000000','Test city','Disposable schema check']);
    query($server,'INSERT INTO wallets(user_id,available) VALUES(?,?)',['preserve',123.45]);
    $runSetup();
    if ((float)query($server,'SELECT available FROM wallets WHERE user_id=?',['preserve'])->fetchColumn() !== 123.45) {
        throw new RuntimeException('Reinitialization changed existing funds.');
    }
    if ((int)query($server,'SELECT COUNT(*) FROM users')->fetchColumn() !== 1) {
        throw new RuntimeException('Reinitialization seeded or replaced accounts.');
    }
    foreach (['proof_files','request_receipts','map_cache','welcome_claims'] as $table) {
        query($server,'SELECT 1 FROM `' . $table . '` LIMIT 1');
    }
    echo "PASS: existing-database setup creates the schema and can repeat without changing account records or wallet balances.\n";
} finally {
    // Only the random, isolated database created by this test is removed.
    if ($created) $server->exec('DROP DATABASE `' . $fixtureName . '`');
}
