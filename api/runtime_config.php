<?php
declare(strict_types=1);

/** Server-only settings; no database credentials are sent to the Flutter app. */
function runtimeConfiguration(array $defaults, ?callable $read = null): array {
    $read ??= 'getenv';
    foreach (['host', 'port', 'database', 'username', 'password'] as $key) {
        $value = $read('ERRANDLY_DB_' . strtoupper($key));
        if ($value !== false) $defaults[$key] = $value;
    }
    foreach (['ssl_ca'=>'ERRANDLY_DB_SSL_CA', 'maps_user_agent'=>'ERRANDLY_MAPS_USER_AGENT'] as $key=>$variable) {
        $value = $read($variable);
        if ($value !== false) $defaults[$key] = $value;
    }
    foreach (['demo'=>'ERRANDLY_DEMO', 'db_tls_required'=>'ERRANDLY_DB_TLS_REQUIRED'] as $key=>$variable) {
        $value = $read($variable);
        if ($value !== false) $defaults[$key] = $value === '1';
    }
    foreach (['support_users'=>'ERRANDLY_SUPPORT_USERS', 'origins'=>'ERRANDLY_ORIGINS'] as $key=>$variable) {
        $value = $read($variable);
        if ($value !== false) $defaults[$key] = array_values(array_filter(array_map('trim', explode(',', $value)), static fn($item) => $item !== ''));
    }
    return $defaults;
}

function databaseConnectionSpec(array $config, bool $withDatabase = true): array {
    $host = (string)$config['host'];
    $port = filter_var($config['port'], FILTER_VALIDATE_INT, ['options'=>['min_range'=>1, 'max_range'=>65535]]);
    if ($host === '' || preg_match('/[;\x00-\x20]/', $host) || $port === false) {
        throw new RuntimeException('Check the database host and port settings.');
    }
    $name = (string)$config['database'];
    if (!preg_match('/^[a-zA-Z][a-zA-Z0-9_]{0,63}$/', $name)) {
        throw new RuntimeException('Check the database name setting.');
    }
    $options = [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
        PDO::ATTR_TIMEOUT => 15,
    ];
    $ca = (string)($config['ssl_ca'] ?? '');
    if (($config['db_tls_required'] ?? false) && $ca === '') {
        throw new RuntimeException('A trusted database CA bundle is required for this deployment.');
    }
    if ($ca !== '') {
        if (!is_file($ca) || !is_readable($ca)) {
            throw new RuntimeException('The configured database CA bundle cannot be read.');
        }
        $options[PDO::MYSQL_ATTR_SSL_CA] = $ca;
        $options[PDO::MYSQL_ATTR_SSL_VERIFY_SERVER_CERT] = true;
    }
    return [
        'dsn'=>'mysql:host=' . $host . ';port=' . $port . ($withDatabase ? ';dbname=' . $name : '') . ';charset=utf8mb4',
        'options'=>$options,
    ];
}
