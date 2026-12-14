const admin = require('firebase-admin');

if (!admin.apps.length) {
  const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
  if (!raw) {
    throw new Error('FIREBASE_SERVICE_ACCOUNT_JSON environment variable is missing.');
  }
  const serviceAccount = JSON.parse(raw);
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
  });
}

const db = admin.firestore();

module.exports = async (req, res) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');

  if (req.method === 'OPTIONS') {
    return res.status(200).end();
  }
  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'Method not allowed' });
  }

  try {
    const { targetUserId, targetEmail, targetRole, title, body, data } = req.body || {};
    if (!title && !body) {
      return res.status(400).json({ error: 'title or body is required' });
    }
    if (!targetUserId && !targetEmail && !targetRole) {
      return res.status(400).json({
        error: 'targetUserId, targetEmail, or targetRole is required',
      });
    }

    const usersCol = db.collection('users');
    const tokenDocs = [];

    if (targetUserId) {
      const doc = await usersCol.doc(String(targetUserId)).get();
      if (doc.exists) {
        tokenDocs.push(doc);
      }
    } else if (targetEmail) {
      const snap = await usersCol
        .where('email', '==', String(targetEmail).trim())
        .get();
      snap.forEach((doc) => tokenDocs.push(doc));
    } else if (targetRole) {
      const snap = await usersCol.where('role', '==', String(targetRole)).get();
      snap.forEach((doc) => tokenDocs.push(doc));
    }

    const tokens = [];
    const tokenToRef = new Map();
    const matchedTargets = [];
    for (const doc of tokenDocs) {
      const u = doc.data() || {};
      const token = typeof u.fcm_token === 'string' ? u.fcm_token.trim() : '';
      if (!token) continue;
      if (targetRole && !targetEmail && !targetUserId && u.role !== targetRole) {
        continue;
      }
      tokens.push(token);
      tokenToRef.set(token, doc.ref);
      matchedTargets.push({
        uid: doc.id,
        email: u.email || '',
        role: u.role || '',
      });
    }

    if (tokens.length === 0) {
      return res.status(200).json({
        sent: 0,
        matchedUsers: tokenDocs.length,
        message: 'No active device tokens found (user may be logged out)',
      });
    }

    const stringData = {};
    if (data && typeof data === 'object') {
      for (const [k, v] of Object.entries(data)) {
        if (v !== undefined && v !== null) {
          stringData[String(k)] = String(v);
        }
      }
    }
    if (title) stringData.title = String(title);
    if (body) stringData.body = String(body);
    if (matchedTargets.length === 1) {
      stringData.target_uid = matchedTargets[0].uid;
      if (matchedTargets[0].role) {
        stringData.target_role = matchedTargets[0].role;
      }
    }

    const response = await admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title: String(title || 'CARfix'),
        body: String(body || ''),
      },
      data: stringData,
      android: {
        priority: 'high',
        ttl: 3600 * 1000,
        notification: {
          channelId: 'carfix_urgent_alerts',
          sound: 'default',
          defaultSound: true,
          defaultVibrateTimings: true,
          notificationPriority: 'PRIORITY_MAX',
          visibility: 'PUBLIC',
        },
      },
    });

    const cleanup = [];
    response.responses.forEach((resp, idx) => {
      if (!resp.success) {
        const code = resp.error && resp.error.code;
        if (
          code === 'messaging/registration-token-not-registered' ||
          code === 'messaging/invalid-registration-token'
        ) {
          const ref = tokenToRef.get(tokens[idx]);
          if (ref) {
            cleanup.push(
              ref.update({
                fcm_token: admin.firestore.FieldValue.delete(),
                fcm_role: admin.firestore.FieldValue.delete(),
              })
            );
          }
        }
      }
    });
    if (cleanup.length > 0) {
      await Promise.allSettled(cleanup);
    }

    return res.status(200).json({
      sent: response.successCount,
      failed: response.failureCount,
      targets: matchedTargets,
    });
  } catch (err) {
    console.error('send-notification error:', err);
    return res.status(500).json({ error: err.message || 'Internal error' });
  }
};
