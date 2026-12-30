# FindIT

## Google and GitHub sign-in setup

The Google and GitHub buttons are currently removed from the app's login
screen. Their Supabase provider configuration and OAuth callback support are
left unchanged; the setup below is only relevant if those buttons are
re-enabled later.

The app uses Supabase OAuth with the Android callback URI
`findit://login-callback/`. Apply
[`supabase/migrations/20261228000000_social_auth_user_profiles.sql`](supabase/migrations/20261228000000_social_auth_user_profiles.sql)
to the Supabase project using the Dashboard's SQL Editor. It creates a
`public.users` row with the `student` role for new Auth users and backfills
users that do not yet have a profile.

## Optional profile pictures

Run
[`supabase/migrations/20261230180000_profile_photos.sql`](supabase/migrations/20261230180000_profile_photos.sql)
in the Supabase SQL Editor before using profile pictures. It adds the nullable
`avatar_path` column to `public.users`; the image itself uses the existing
`item-images` Storage bucket and the same per-user folder as item photos.

The signup photo is optional and limited to 5 MB. If email confirmation is
enabled and Supabase does not return a session at signup, FindIT keeps the
selected picture locally and uploads it after the user verifies their email
and signs in on that device. The profile screen also lets a signed-in user add
or change their picture.

Configure both providers in the Supabase Dashboard under **Authentication >
Providers**:

1. Enable Google and provide a Google **Web application** OAuth client ID and
   client secret. In Google Cloud Console, add this authorized redirect URI to
   that client:
   `https://rvczvauvybapojazhila.supabase.co/auth/v1/callback`
2. Enable GitHub and provide a GitHub OAuth App client ID and client secret.
   Set its **Authorization callback URL** to the same Supabase URL above.
3. Under **Authentication > URL Configuration**, add
   `findit://login-callback/` to the allowed redirect URLs.

The redirect URI in the Supabase provider configuration is the Supabase
callback URL; the allowed app redirect is the `findit://` URL. They serve
different steps of the OAuth flow and both must be configured.

## Approved-claim communication

After the user-profile migration, run
[`supabase/migrations/20261228213000_claim_communication.sql`](supabase/migrations/20261228213000_claim_communication.sql)
in the Supabase SQL Editor. It adds the private message table, participant
RLS, approved-claim contact RPCs, and real-time message notifications. It
expects the existing `public.claims`, `public.items`, `public.users`, and
`public.notifications` tables and their columns used by the app.

Phone details are returned only by the contact RPC when the signed-in user is
the owner or claimant of an approved claim. WhatsApp links use the registered
number with non-digit characters removed; store phone numbers with the country
calling code for WhatsApp compatibility.

## Claim chat inbox and Android message notifications

Run each migration that has not already been applied, in this order, in the
Supabase SQL Editor:

1. [`supabase/migrations/20261228000000_social_auth_user_profiles.sql`](supabase/migrations/20261228000000_social_auth_user_profiles.sql)
2. [`supabase/migrations/20261228213000_claim_communication.sql`](supabase/migrations/20261228213000_claim_communication.sql)
3. [`supabase/migrations/20261229195600_chat_inbox_acceptance_push.sql`](supabase/migrations/20261229195600_chat_inbox_acceptance_push.sql)
4. [`supabase/migrations/20261230180000_profile_photos.sql`](supabase/migrations/20261230180000_profile_photos.sql)
5. [`supabase/migrations/20261230190000_user_display_profiles.sql`](supabase/migrations/20261230190000_user_display_profiles.sql)

The third migration extends the existing `claim_messages` table; it does not
replace it. It creates the private conversation state and device-token tables,
enables approved-participant RLS, enforces the two-message request limit in a
database trigger, stores receiver acceptance, and adds unread/read tracking.
Realtime is enabled for the message and conversation tables.
It also drops and recreates `accept_claim_chat(uuid)` so an existing function
with an older return type can be safely replaced.

If the app reports `PGRST202` for `get_my_claim_conversations`, apply any
missing migrations above. If the migration is already applied, run this in
the Supabase SQL Editor to refresh PostgREST's function cache:

```sql
NOTIFY pgrst, 'reload schema';
```

The fifth migration adds profile-only RPCs for public item owners and approved
chat participants. It exposes only the display name and avatar path, not email
or phone numbers.

The inbox is available from the new chat icon in the signed-in home AppBar.
The first participant to message after approval starts the request. They may
send two messages until the receiver accepts. Both participants can then
message normally. The claim must remain approved; the database rejects access
and sends if it is not. Message read status and inbox counts are stored in
Supabase.

### Deploy trusted FCM delivery with Supabase Edge Functions

Push delivery uses a Supabase Edge Function; deploying this path does not
require Firebase Cloud Functions or the Firebase Blaze plan. Supabase Edge
Functions have free-tier limits, so usage beyond the current Supabase quota
may require a paid plan. FCM credentials and the webhook secret stay on the
server and must never be added to Flutter or committed to the repository.

1. In Firebase Console for project `findit-35445`, open **Project settings >
   Service accounts** and generate a private key JSON. Ensure the account can
   send Firebase Cloud Messaging messages (the Firebase Cloud Messaging API
   must be enabled).
2. In Supabase **Edge Functions > Secrets**, add:
   - `FCM_SERVICE_ACCOUNT_JSON`: the complete downloaded service-account JSON.
   - `CLAIM_MESSAGE_WEBHOOK_SECRET`: a random secret of at least 32 characters.
     Generate one in PowerShell with:

     ```powershell
     node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
     ```

   Supabase supplies `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` to the
   hosted function runtime. Do not copy the service-role key into Flutter or
   source control.
3. From the project root, link and deploy the function. `--no-verify-jwt` is
   needed because the Database Webhook does not send a user JWT; the function
   still requires the secret header on every request.

   ```powershell
   cd C:\FlutterProjects\findit
   npx supabase login
   npx supabase link --project-ref rvczvauvybapojazhila
   npx supabase functions deploy claim-message-push --no-verify-jwt
   ```

4. In Supabase **Database > Webhooks**, create and enable a webhook:
   - Schema: `public`
   - Table: `claim_messages`
   - Event: `INSERT`
   - Method: `POST`
   - URL: `https://rvczvauvybapojazhila.supabase.co/functions/v1/claim-message-push`
   - Headers: `Content-Type: application/json` and
     `x-webhook-secret` set to the exact value stored as
     `CLAIM_MESSAGE_WEBHOOK_SECRET`.
   - Keep the default Supabase webhook payload.

The Edge Function re-reads the message and claim from Supabase, verifies the
claim is approved and that the sender and recipient are participants, then
sends the push through FCM HTTP v1. It uses the Android
`findit_chat_alerts_v2` sound-enabled channel. Foreground notifications are
displayed by Flutter Local Notifications; background/terminated notification
taps should open the associated chat.

For delivery diagnostics, verify that each signed-in device has a row in
`public.user_push_tokens` and that the Supabase Database Webhook succeeds.
Check the Edge Function logs for successful deliveries. Android notification
permission and the FindIT notification channel must also be enabled in Android
Settings. After changing the Edge Function source, redeploy with:

```powershell
npx supabase functions deploy claim-message-push --no-verify-jwt
```

### Install, build, and test

```powershell
cd C:\FlutterProjects\findit
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Install the release APK on two Android devices (or two separate Android
emulators) and sign in with two accounts:

1. Create an item with account A and submit a claim with account B.
2. With A, approve the claim. Before approval, confirm neither account can
   open or send messages for it.
3. With one approved participant, send two messages. Confirm the sender is
   blocked at two and the other participant sees **Accept Chat Request**.
4. Accept from the receiving account. Confirm both accounts can now send and
   messages appear in real time.
5. Leave one app in the background and send a message from the other device.
   Confirm the push shows sender, item and preview; tap it and verify it opens
   the matching conversation. Also test while the recipient app is terminated.
6. Send while the recipient has the conversation closed. Confirm its inbox
   unread count and AppBar badge increase, then clear when that chat is opened.
7. Try a pending or rejected claim and a third account; neither should be able
   to read or send messages.
