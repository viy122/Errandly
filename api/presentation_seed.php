<?php
declare(strict_types=1);
if (PHP_SAPI !== 'cli') { http_response_code(404); exit; }
require_once __DIR__ . '/commands.php';

/** Explicit, one-time fixtures for an empty presentation database, never real users. */
function seedPresentation(PDO $db, string $manifest): bool {
    $accounts = json_decode($manifest, true, 16, JSON_THROW_ON_ERROR);
    $names = ['mia'=>'Mia Santos','nico'=>'Nico Reyes','bea'=>'Bea Cruz','leo'=>'Leo Garcia'];
    if (!is_array($accounts) || array_keys($accounts) !== array_keys($names)) {
        throw new RuntimeException('Presentation seed requires exactly four prepared accounts.');
    }
    foreach ($accounts as $key=>$account) {
        $hash = is_array($account) ? ($account['hash'] ?? '') : '';
        if (!is_string($hash) || (password_get_info($hash)['algoName'] ?? 'unknown') === 'unknown') {
            throw new RuntimeException('Presentation accounts require password hashes.');
        }
    }
    if ((int)query($db,"SELECT GET_LOCK('errandly_presentation_seed',10)")->fetchColumn() !== 1) {
        throw new RuntimeException('Presentation initializer is already running.');
    }
    try {
        $db->beginTransaction();
        $count = (int)query($db,'SELECT COUNT(*) FROM users')->fetchColumn();
        if ($count > 0) {
            foreach (array_keys($names) as $key) {
                if (!query($db,'SELECT id FROM users WHERE id=? AND email=?',
                    ['presentation_'.$key,$key.'@demo.errandly.example'])->fetchColumn()) {
                    throw new RuntimeException('Refusing to seed a database that already has unrelated accounts.');
                }
            }
            $db->commit();
            return false; // Preserve changed passwords, balances, errands and new registrations.
        }
        $index = 0;
        foreach ($names as $key=>$name) {
            $id = 'presentation_'.$key;
            query($db,'INSERT INTO users(id,email,password_hash,name,phone,location,bio,verified,email_verified,phone_verified,id_verified) VALUES(?,?,?,?,?,?,?,1,1,1,1)',
                [$id,$key.'@demo.errandly.example',$accounts[$key]['hash'],$name,
                 '+63000000000'.(++$index),'Nasugbu, Batangas',
                 'Fictional presentation account. Test verification and simulated coins only.']);
            query($db,'INSERT INTO wallets(user_id,available) VALUES(?,2000)',[$id]);
            ledger($db,$id,'Top Up',2000,'Presentation opening balance - simulated coins; no real money');
            notice($db,$id,'Wallet','Your presentation wallet is ready. Test coins have no cash value.');
        }
        $rows = [
            ['mia','Deliver a sealed envelope','Delivery','Town plaza, Nasugbu','Public library entrance, Nasugbu',40,600,'Bring a sealed sample envelope to the library entrance.'],
            ['bea','Collect a prepaid parcel','Pickup','Town plaza, Nasugbu','Public market entrance, Nasugbu',80,1800,'Pick up a prepaid sample parcel. No purchase or cash advance is needed.'],
            ['leo','Bring a borrowed book back','Delivery','Public library entrance, Nasugbu','Town plaza, Nasugbu',60,900,'Return a sample book. Confirm the handoff location in chat.'],
            ['mia','Deliver prepaid printed notes','Printing','Town plaza, Nasugbu','Public library entrance, Nasugbu',50,700,'Collect and deliver already printed, prepaid notes. No printing payment is required.'],
            ['bea','Deliver a sample school form','Document Submission','Public market entrance, Nasugbu','Town plaza, Nasugbu',70,1600,'Deliver a sample form for the presentation. Do not use personal documents.'],
            ['leo','Hold a place in a sample queue','Queueing','Town plaza, Nasugbu','Town plaza, Nasugbu',80,300,'Presentation task: coordinate a short queue demonstration at the plaza.'],
            ['mia','Bring a charger across town','Others','Public library entrance, Nasugbu','Public market entrance, Nasugbu',90,2200,'Collect a sample charger and deliver it to the agreed meeting point.'],
            ['nico','Deliver a reusable tote bag','Delivery','Town plaza, Nasugbu','Public library entrance, Nasugbu',60,800,'Deliver an empty reusable bag. This account can request and run errands.'],
        ];
        foreach ($rows as $i=>$row) {
            command($db,'presentation_'.$row[0],'post',[
                'method'=>'Errandly Wallet',
                'errand'=>[
                    'id'=>'presentation_errand_'.($i+1),'title'=>$row[1],'category'=>$row[2],
                    'pickup'=>$row[3],'destination'=>$row[4],'fee'=>$row[5],'distance'=>$row[6],
                    'description'=>$row[7],'budget'=>0,'area'=>'Nasugbu, Batangas',
                    'transport'=>$row[6]>=1000?'Motorcycle':'On foot',
                    'instructions'=>'Presentation sample only. Message before meeting; use public handoff locations.',
                    'deadline'=>gmdate('c',time()+(7*86400)+($i*3600)),
                ],
            ]);
        }
        $db->commit();
        return true;
    } catch (Throwable $error) {
        if ($db->inTransaction()) $db->rollBack();
        throw $error;
    } finally {
        query($db,"SELECT RELEASE_LOCK('errandly_presentation_seed')");
    }
}

if (realpath($_SERVER['SCRIPT_FILENAME'] ?? '') === __FILE__) {
    $manifest = getenv('ERRANDLY_PRESENTATION_ACCOUNTS');
    if ($manifest === false || trim($manifest) === '') {
        throw new RuntimeException('No explicitly prepared presentation account manifest was supplied.');
    }
    echo seedPresentation(db(),$manifest)
        ? "Created four fictional accounts and eight presentation errands.\n"
        : "Presentation accounts already exist; all records preserved.\n";
}
