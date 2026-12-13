# CARfix Vercel Push Notification API

Serverless endpoint (`POST /api/send-notification`) for sending real Android/iOS phone notifications via Firebase Cloud Messaging (HTTP v1) across CARfix roles.

## Setup (2 minutes)
1. In **Firebase Console → Project Settings → Service accounts**, click **Generate new private key** to download your Firebase service account JSON.
2. Deploy this folder to Vercel:
   ```bash
   cd carfix/vercel_push_api
   npm i -g vercel
   vercel --prod
   ```
3. In **Vercel Dashboard → Project Settings → Environment Variables**, add:
   - **Name:** `FIREBASE_SERVICE_ACCOUNT_JSON`
   - **Value:** the full JSON contents of your Firebase service account key file
   Then redeploy (`vercel --prod`).
4. Set your deployed URL in `carfix/lib/core/services/push_notification_service.dart` (`vercelPushEndpoint`) or pass `--dart-define=CARFIX_PUSH_URL=https://YOUR-VERCEL-URL.vercel.app/api/send-notification`.
