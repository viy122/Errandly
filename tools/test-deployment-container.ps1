#requires -Version 7.0
param([string]$Image = 'errandly-api:deployment-check', [int]$Port = 19090)
$ErrorActionPreference = 'Stop'
$containerName = 'errandly-deploy-check-' + [Guid]::NewGuid().ToString('N').Substring(0, 10)

# Only bind the disposable test server to this computer. No real DB credentials.
& docker run --rm --detach --name $containerName --publish "127.0.0.1:${Port}:10001" `
    --env PORT=10001 --env ERRANDLY_INITIALIZE_SCHEMA=0 --env ERRANDLY_DB_HOST=127.0.0.1 `
    --env ERRANDLY_DB_TLS_REQUIRED=0 --env ERRANDLY_DB_SSL_CA= $Image | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Could not start the disposable deployment container.' }
try {
    $base = "http://127.0.0.1:$Port"
    $ready = $false
    for ($attempt = 0; $attempt -lt 20; $attempt++) {
        try {
            $response = Invoke-WebRequest "$base/healthz" -SkipHttpErrorCheck -TimeoutSec 2
            $ready = $true
            break
        } catch { Start-Sleep -Milliseconds 300 }
    }
    if (-not $ready) { throw 'Apache did not bind the configured PORT.' }
    if ($response.StatusCode -ne 503 -or ($response.Content | ConvertFrom-Json).error -ne 'Service temporarily unavailable. Please try again.') {
        throw 'Unavailable database did not return the expected JSON health error.'
    }
    foreach ($path in @('/api/config.example.php', '/api/runtime_config.php', '/api/setup.php', '/api/presentation_seed.php', '/api/schema.sql', '/api/bootstrap.php')) {
        $blocked = Invoke-WebRequest "$base$path" -SkipHttpErrorCheck -TimeoutSec 3
        if ($blocked.StatusCode -ne 403) { throw "A private backend file was exposed: $path" }
    }
    $api = Invoke-WebRequest "$base/api/index.php?action=health" -SkipHttpErrorCheck -TimeoutSec 3
    if ($api.StatusCode -ne 503 -or $api.Headers['Content-Type'] -notlike '*application/json*') {
        throw 'The public API route did not return JSON.'
    }
    & docker exec $containerName php -r 'foreach (["pdo_mysql","mbstring","curl","openssl"] as $module) { if (!extension_loaded($module)) exit(1); } if (!is_readable("/etc/ssl/certs/ca-certificates.crt") || is_file("/var/www/html/api/config.local.php")) exit(2);'
    if ($LASTEXITCODE -ne 0) { throw 'Missing PHP dependencies/CA bundle, or a local secret was copied into the image.' }
    Write-Output 'PASS: configured PORT, health/API JSON errors, private-file restrictions, PHP extensions, trusted CA bundle and exclusion of local credentials.'
} finally {
    # This exact container was created above; it has no persistent data or volumes.
    & docker stop --time 5 $containerName | Out-Null
}
