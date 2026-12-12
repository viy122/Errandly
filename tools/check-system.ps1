param(
    [string]$Php = 'C:\xampp\php\php.exe',
    [string]$Flutter = 'flutter',
    [switch]$SkipFlutter
)
$ErrorActionPreference = 'Stop'
# HTTP fixtures use this local endpoint and the project's configured test database.
$ApiUrl = 'http://127.0.0.1/errandly/api/index.php'
try {
    $health = Invoke-RestMethod -Uri "${ApiUrl}?action=health" -TimeoutSec 10
    if (-not $health.ok -or $health.storage -ne 'mysql') { throw 'Database health check failed.' }
} catch { throw 'The local backend is unavailable. Start Apache and MySQL in XAMPP, wait until ready, then retry.' }
Push-Location "$PSScriptRoot/.."
try {
    $checks = @('api/tests.php','api/proof_tests.php','api/map_tests.php','test/purchase_currency_php_test.php','test/wallet_rates_php_test.php','test/transaction_receipts_php_test.php','test/private_chat_php_test.php','test/recovery_php_test.php','test/retry_commands_php_test.php','test/business_model_php_test.php','test/two_session_http_test.php')
    foreach ($check in $checks) {
        & $Php $check --database
        if ($LASTEXITCODE -ne 0) { throw "Failed: $check" }
    }
    if (-not $SkipFlutter) {
        & $Flutter analyze --no-pub
        if ($LASTEXITCODE -ne 0) { throw 'Flutter analysis failed.' }
        & $Flutter test --no-pub
        if ($LASTEXITCODE -ne 0) { throw 'Flutter tests failed.' }
    }
    Write-Output 'PASS: local system checks completed. This does not enable simulated providers or replace physical-phone testing.'
} finally { Pop-Location }
