# linkguard

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Admin-managed banners

The home carousel listens to the `banners` collection in the configured
Firebase project. Add one Firestore document per banner with these fields:

| Field | Type | Description |
| --- | --- | --- |
| `imageUrl` | string | HTTPS download URL for the image in Firebase Storage |
| `active` | boolean | Set to `true` to show the banner |
| `order` | number | Sort order; lower values appear first |

The carousel rotates through every active banner every four seconds. It uses
Firestore's live updates, so adding, changing, or deactivating a banner updates
the app automatically. Firestore rules must allow the app to read active banner
documents; keep write access restricted to admins.

## OpenAI URL analysis

URL analysis uses a Cloudflare Worker as a backend proxy. The Flutter screen
does not ask for an API key, and the OpenAI key is stored as a Worker secret,
not in the app.

1. Install the Worker dependencies from `worker`:

   ```powershell
   cd worker
   npm install
   ```

2. Set the replacement OpenAI key as a secret. The command prompts for the
   value; do not put the key in source code, build arguments, or chat:

   ```powershell
   npx wrangler secret put OPENAI_API_KEY
   ```

3. Deploy the Worker:

   ```powershell
   npm run deploy
   ```

4. The app is configured to use the deployed Worker URL by default. To use a
   different Worker URL, override it when running or building:

   ```powershell
   flutter run --dart-define=ANALYSIS_API_URL=https://your-worker.workers.dev
   ```

   Use the same `--dart-define` option with `flutter build apk` for release
   builds. The Worker URL is public and is not a secret.

The Worker rate-limits requests by client IP, but this is an approximate abuse
control, not authentication. OpenAI API usage is billed separately from
ChatGPT and charged to the OpenAI API account. Revoke any API key previously
shared in chat and use a newly created key only as the Worker secret.
