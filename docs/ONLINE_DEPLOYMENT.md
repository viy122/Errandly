# Free online database and API deployment

Target: a MySQL-compatible TiDB Cloud Starter database and one free Docker web
service on Render. The Android client connects to the HTTPS PHP API; database
credentials stay on the server. The local XAMPP database is not reset or replaced.

## Files

- `Dockerfile`, `.dockerignore`, `deploy/apache.conf`, `deploy/php.ini`,
  `deploy/start.sh`: PHP 8.3/Apache with PDO MySQL, mbstring, cURL, CA certificates,
  private backend files, upload limits and automatic non-destructive schema setup.
- `render.yaml`: one free Singapore web service with secret environment prompts,
  verified database TLS, a database-backed health endpoint and manual deploys.
- `api/runtime_config.php`: environment settings, connection validation and trusted
  CA/certificate verification. Existing local defaults remain available.
- `api/setup.php --existing-database`: initializes tables/migrations in an already
  provisioned database without requiring CREATE DATABASE privileges.
- `test/deployment_config_php_test.php`: connection configuration and TLS checks.
- `tools/test-deployment-container.ps1`: verifies the actual container's HTTP
  routing, configurable port, private-file restrictions and required extensions.
- `test/schema_setup_php_test.php`: creates a disposable local database, runs the
  initializer twice and checks that accounts and balances survive the second run.

## Hosting accounts and provisioning

1. Sign in to TiDB Cloud. Create a **Starter, MySQL-compatible, free** instance.
   Choose Singapore if available; keep consumption-based billing disabled. A
   paid upgrade, payment method or spending limit is not required for this setup.
2. In its SQL editor, create the `errandly` database:

   ```sql
   CREATE DATABASE IF NOT EXISTS errandly CHARACTER SET utf8mb4;
   ```

3. In Connect, obtain the public endpoint, port and full username including its
   instance prefix. The account owner generates/sets the database password. Keep
   that password out of chat, source control, screenshots and the APK.
4. Sign in to Render and create a Blueprint from this repository and `render.yaml`.
   Select the Free plan. Enter the database host, full username and password in
   the private environment fields. The default database port is 4000; use the
   actual port shown by TiDB if different.
5. Allow the Render service's displayed outbound IP ranges in the TiDB database
   firewall. Add only the development machine's current public IP temporarily if
   a database import from that machine is needed. Do not open MySQL on the laptop.
6. Deploy. Startup runs schema creation/migrations without demo seeding or reset.
   Verify `https://<actual-service-host>/healthz` returns HTTP 200 and MySQL storage.
   The final API URL is `https://<actual-service-host>/api/index.php`.

The actual hostname is assigned during deployment; no placeholder URL is built
into an online APK.

## Existing records versus presentation fixtures

The account owner chooses whether to copy the existing database to TiDB or start
with an isolated presentation database. No existing local records are uploaded
automatically. Existing data includes profiles, password hashes, messages, wallet
records and private proof images; import it only into the chosen private database.
Proof image bytes already live in the `proof_files` table, so they do not depend
on the web service's ephemeral disk. An import must preserve IDs, foreign keys,
timestamps, balances and binary image bytes. Sessions should be re-created by login.

For fresh presentation data, use separately provisioned test accounts with private
credentials and clearly simulated balances. Do not expose the local well-known
demo passwords on a public service. Existing demo verification and money-transfer
commands remain disabled/restricted; a hosted API is not a real payment or identity
provider. New users cannot bypass existing verification requirements.

For the explicitly selected fresh presentation database, run
`php tools/prepare-presentation-accounts.php` once. It creates private random
passwords and a hash-only manifest under ignored `build/cloud-presentation/`.
Keep the credentials text file private and put the contents of `accounts.json`
in Render's `ERRANDLY_PRESENTATION_ACCOUNTS` secret environment variable.
The CLI-only startup initializer creates four fictional, test-verified accounts
and eight prepaid/no-purchase errands, with opening simulated balances recorded
in the ledger. Posting uses the actual command implementation to reserve fees.
It refuses databases containing unrelated existing accounts. Subsequent starts
preserve passwords, balances, completed errands, and later registrations.
Remove the manifest environment variable after the first successful deployment.
These fixture verification flags do not represent real email, SMS or ID checks.

## Verify before distributing the APK

- Check the database TLS cipher and schema, and run a rolled-back transactional
  write/read check against the actual cloud instance.
- Exercise credential login, session restore, posting and acceptance with two
  separate test accounts; a user must not accept their own post.
- Confirm wallet/ledger amounts and private proof upload/download permissions.
- Check a fresh login after API restart to confirm the records stay in TiDB.
- Check the app using mobile data or another network while XAMPP is stopped.

After those checks, build the online presentation APK with the actual HTTPS API:

```powershell
flutter build apk --profile --dart-define=API_URL=https://ACTUAL-HOST/api/index.php
```

Use the regular application ID, with `ERRANDLY_OFFLINE_DEMO` unset/false. Deliver
it as **Errandly-Online.apk**. It supersedes the laptop-database test APK when both
use the same signing key. The separate **Errandly Demo** app can remain installed
as an offline backup. Release/Play Store builds require the existing private
release signing configuration; a profile APK is a test-signed presentation build.

## Free-service limits

TiDB Starter has free storage and Request Unit quotas. Render Free can sleep after
15 minutes idle and take roughly a minute to wake. Open and verify the API before
the presentation. Free hosting is suitable for this controlled prototype; enabling
it does not connect payments, email/SMS verification or background push delivery.

References: [TiDB free plans](https://docs.pingcap.com/tidbcloud/select-cluster-tier/),
[TiDB public TLS connections](https://docs.pingcap.com/tidbcloud/connect-via-standard-connection-serverless/),
[Render Free](https://render.com/docs/free),
[Render Docker](https://render.com/docs/docker).

## Presentation deployment status

The presentation API is deployed at
`https://errandly-api.onrender.com/api/index.php` on Render Free, using the private
`errandly` database in a TiDB Starter Singapore instance. Database TLS certificate
and cipher checks are enforced by the server. `/healthz` returned HTTP 200 with
`ok: true`, `storage: mysql`, and `demo: false`.

Four fictional accounts were provisioned with unique private passwords. Thirty-two
additional errands were posted through the actual API, bringing the presentation
data to 40 available errands, all in Nasugbu, Batangas, with sample distances up to
3.2 km. One separate rehearsal errand is completed. No XAMPP records were uploaded.
The one-time account manifest was removed from the service after initialization.

Live HTTPS checks passed for all four credential logins, authenticated session
reads, posting, retry protection, two-account acceptance, progress, private proof
upload/download and access restrictions, handoff PIN, and a single earnings release.
After redeploying the existing image without the initializer, a read-only database
query confirmed four accounts, 40 posted errands, one completed errand, zero errands
outside Nasugbu, the preserved proof payload checksum, and the unchanged combined
wallet balance of 5,008 simulated CY. The restarted API was healthy.

`Errandly-Online.apk` was built for Android 7+ with the actual HTTPS URL, and its APK
signature, ZIP integrity, native plugin registration and compiled endpoint for all
three CPU architectures were checked. Private credentials, APK and installation
guide are delivered separately in the owner's Downloads folder, not committed.
Physical-device installation, camera/location permissions and a mobile-data
rehearsal still require checking on the actual Android phone. This is a test-signed
presentation build; real payments, OTP/identity providers and push delivery remain
unconnected.
