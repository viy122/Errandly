<?php
declare(strict_types=1);
require_once __DIR__ . '/../api/runtime_config.php';

function deploymentCheck(bool $ok, string $message): void {
    if (!$ok) throw new RuntimeException($message);
}
function rejectsConfiguration(callable $action): void {
    try { $action(); } catch (RuntimeException $error) { return; }
    throw new RuntimeException('Unsafe connection settings were accepted.');
}
$defaults = require __DIR__ . '/../api/config.example.php';
$local = runtimeConfiguration($defaults, static fn(string $key) => false);
$spec = databaseConnectionSpec($local);
deploymentCheck($spec['dsn'] === 'mysql:host=127.0.0.1;port=3306;dbname=errandly;charset=utf8mb4', 'Local XAMPP connection changed.');
deploymentCheck(!isset($spec['options'][PDO::MYSQL_ATTR_SSL_CA]), 'Local connections unexpectedly require a cloud CA.');
deploymentCheck($spec['options'][PDO::ATTR_EMULATE_PREPARES] === false, 'Native prepared statements must stay enabled.');

$bundle = tempnam(sys_get_temp_dir(), 'errandly-ca-');
try {
    $environment = [
        'ERRANDLY_DB_HOST'=>'gateway.example.invalid',
        'ERRANDLY_DB_PORT'=>'4000',
        'ERRANDLY_DB_DATABASE'=>'errandly_online',
        'ERRANDLY_DB_USERNAME'=>'tenant.app',
        'ERRANDLY_DB_PASSWORD'=>'test-only-secret',
        'ERRANDLY_DB_SSL_CA'=>$bundle,
        'ERRANDLY_DB_TLS_REQUIRED'=>'1',
        'ERRANDLY_DEMO'=>'0',
        'ERRANDLY_ORIGINS'=>' https://app.example.invalid, https://demo.example.invalid, ',
        'ERRANDLY_SUPPORT_USERS'=>' owner, reviewer ',
    ];
    $cloud = runtimeConfiguration($defaults, static fn(string $key) => $environment[$key] ?? false);
    $spec = databaseConnectionSpec($cloud);
    deploymentCheck($cloud['demo'] === false, 'Public deployment must disable prototype commands.');
    deploymentCheck($cloud['password'] === 'test-only-secret', 'Server secret was not loaded.');
    deploymentCheck(!str_contains($spec['dsn'], 'test-only-secret'), 'Password appeared in the DSN.');
    deploymentCheck($cloud['origins'] === ['https://app.example.invalid','https://demo.example.invalid'], 'Origin allowlist was not parsed correctly.');
    deploymentCheck($cloud['support_users'] === ['owner','reviewer'], 'Support permissions changed.');
    deploymentCheck($spec['options'][PDO::MYSQL_ATTR_SSL_CA] === $bundle, 'Cloud connection did not use the supplied CA.');
    deploymentCheck($spec['options'][PDO::MYSQL_ATTR_SSL_VERIFY_SERVER_CERT] === true, 'Certificate verification must not be disabled.');
    deploymentCheck(!str_contains(databaseConnectionSpec($cloud, false)['dsn'], 'dbname='), 'Server-only connection selected a database.');
    rejectsConfiguration(fn()=>databaseConnectionSpec([...$cloud, 'ssl_ca'=>'']));
    rejectsConfiguration(fn()=>databaseConnectionSpec([...$cloud, 'ssl_ca'=>$bundle.'.missing']));
    rejectsConfiguration(fn()=>databaseConnectionSpec([...$cloud, 'host'=>'gateway;dbname=other']));
    rejectsConfiguration(fn()=>databaseConnectionSpec([...$cloud, 'port'=>'0']));
    rejectsConfiguration(fn()=>databaseConnectionSpec([...$cloud, 'database'=>'errandly;other']));
    $nativeOnly = runtimeConfiguration($defaults, static fn($key) => $key === 'ERRANDLY_ORIGINS' ? '' : false);
    deploymentCheck($nativeOnly['origins'] === [], 'Native-only deployments must not introduce wildcard CORS.');
    echo "PASS: unchanged local defaults, cloud environment settings, mandatory TLS/CA verification, secret handling, origin allowlist and support permissions.\n";
} finally {
    unlink($bundle);
}
