<?php
declare(strict_types=1);
if (PHP_SAPI !== 'cli') { http_response_code(404); exit; }
$output = __DIR__.'/../build/cloud-presentation';
if (!is_dir($output) && !mkdir($output,0700,true)) throw new RuntimeException('Cannot create private output folder.');
foreach (['accounts.json','Errandly-Presentation-Credentials.txt'] as $file) {
    if (file_exists($output.'/'.$file)) throw new RuntimeException('Prepared credentials already exist; refusing to replace them.');
}
$manifest = [];
$credentials = "ERRANDLY ONLINE PRESENTATION ACCOUNTS\n\n";
$credentials .= "These are fictional test accounts, not real identities. Keep this file private.\n";
$credentials .= "Each account can switch between Requester and Runner after login.\n\n";
foreach (['mia'=>'Mia Santos','nico'=>'Nico Reyes','bea'=>'Bea Cruz','leo'=>'Leo Garcia'] as $key=>$name) {
    $password = 'E!'.bin2hex(random_bytes(10)).'a9';
    $manifest[$key] = ['hash'=>password_hash($password,PASSWORD_BCRYPT)];
    $credentials .= "$name\nEmail: $key@demo.errandly.example\nPassword: $password\n\n";
}
$credentials .= "Suggested presentation: Mia posts/owns errands; Nico accepts one in Runner mode.\n";
$credentials .= "Bea and Leo supply additional nearby errands. All four can use either role.\n\n";
$credentials .= "Each starts with 2,000 simulated CY; posting holds each errand's fee and service fee.\n";
$credentials .= "Eight prepaid/no-purchase errands are included. No real payments, withdrawals,\n";
$credentials .= "email/SMS verification, or identity checks are connected. Test verification flags\n";
$credentials .= "apply only to these fixtures; new accounts still follow normal backend rules.\n\n";
$credentials .= "Use Errandly-Online.apk only after the online API is confirmed ready.\n";
$credentials .= "Hosting may sleep when idle. Open the app ahead of the presentation.\n";
file_put_contents($output.'/accounts.json',json_encode($manifest,JSON_THROW_ON_ERROR));
file_put_contents($output.'/Errandly-Presentation-Credentials.txt',$credentials);
echo "Prepared four unique account passwords and private hashes in build/cloud-presentation. No database was changed.\n";
