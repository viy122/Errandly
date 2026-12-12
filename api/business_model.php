<?php
declare(strict_types=1);
// All helpers run inside the command transaction; lock wallets before claims.
function promoBalance(PDO $db,string $user): float {
    return (float)(query($db,'SELECT remaining FROM welcome_claims WHERE user_id=? AND expires_at>UTC_TIMESTAMP()',[$user])->fetchColumn() ?: 0);
}
function grantWelcome(PDO $db,string $user): void {
    walletLocks($db,[$user]);
    $u=query($db,'SELECT * FROM users WHERE id=?',[$user])->fetch();
    if (!$u['welcome_eligible'] || !$u['email_verified'] || !$u['phone_verified'] || !$u['id_verified']) return;
    // Serial campaign lock prevents crossing the 200-user / 1,000-credit cap.
    $campaign=query($db,"SELECT awarded FROM reward_campaigns WHERE id='welcome' FOR UPDATE")->fetchColumn();
    if ($campaign === false || (int)$campaign>=200) return;
    $email=hash('sha256',strtolower(trim($u['email'])));
    $phone=hash('sha256',preg_replace('/^0/','63',preg_replace('/\D/','',$u['phone'])));
    if (query($db,'SELECT 1 FROM welcome_claims WHERE user_id=? OR email_hash=? OR phone_hash=?',[$user,$email,$phone])->fetchColumn()) return;
    query($db,'INSERT INTO welcome_claims(user_id,email_hash,phone_hash,remaining,expires_at) VALUES(?,?,?,?,DATE_ADD(UTC_TIMESTAMP(),INTERVAL 30 DAY))',[$user,$email,$phone,5]);
    query($db,"UPDATE reward_campaigns SET awarded=awarded+1 WHERE id='welcome'");
    ledger($db,$user,'Welcome Reward',5,'Service-fee discount only; expires in 30 days',null,'PRM');
    notice($db,$user,'Wallet','5 welcome promo credits added. Service fees only; valid for 30 days.');
}
function restorePromo(PDO $db,array $e): void {
    if ((float)$e['promo_discount']<=0) return;
    $q=query($db,'UPDATE welcome_claims SET remaining=remaining+? WHERE user_id=? AND expires_at>UTC_TIMESTAMP()',[$e['promo_discount'],$e['owner_id']]);
    if ($q->rowCount()) ledger($db,$e['owner_id'],'Promo Restored',(float)$e['promo_discount'],$e['title'].' • cancellation/expiry',$e['id'],'PRM');
}
function restoreEarnings(PDO $db,array $e,float $refund): void {
    $value=min((float)$e['secured_earnings'],max(0,$refund));
    if ($value>0) query($db,'UPDATE wallets SET withdrawable=withdrawable+? WHERE user_id=?',[$value,$e['owner_id']]);
}
