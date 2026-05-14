import * as admin from 'firebase-admin';
import * as functions from 'firebase-functions';
import * as express from 'express';
import * as cors from 'cors';

import { projectAuthMiddleware } from './middleware/auth';
import {
  createPayment,
  getPaymentByTransactionId,
  getPaymentByOrderId,
} from './handlers/payment';
import { payout, getPayoutStatus } from './handlers/transfer';
import { getBalance } from './handlers/balance';
import { checkCustomerStatus } from './handlers/customerStatus';

// Initialize Firebase Admin SDK (once, at module level)
admin.initializeApp();

const app = express();

// CORS — allow requests from the MonCash portal and any developer app
app.use(
  cors({
    origin: true, // Allow all origins (Flutter apps use non-browser HTTP)
    methods: ['GET', 'POST', 'OPTIONS'],
    allowedHeaders: [
      'Content-Type',
      'Accept',
      'X-Project-Key',
      'X-Environment',
    ],
  }),
);

app.use(express.json());

// ─── Auth middleware on all routes ───────────────────────────────────────────
app.use(projectAuthMiddleware);

// ─── Payment routes ───────────────────────────────────────────────────────────
app.post('/createPayment', createPayment);
app.post('/getPaymentByTransactionId', getPaymentByTransactionId);
app.post('/getPaymentByOrderId', getPaymentByOrderId);

// ─── Customer route ───────────────────────────────────────────────────────────
app.post('/checkCustomerStatus', checkCustomerStatus);

// ─── Payout routes ────────────────────────────────────────────────────────────
app.post('/payout', payout);
app.post('/getPayoutStatus', getPayoutStatus);

// ─── Balance route ────────────────────────────────────────────────────────────
app.get('/getBalance', getBalance);

// ─── Health check (no auth) ───────────────────────────────────────────────────
app.get('/health', (_req: express.Request, res: express.Response) => {
  res.json({ status: 'ok', service: 'moncash-platform', version: '1.0.0' });
});

// Export as a single Firebase HTTPS function named "moncash"
// All Flutter SDK paths will be: /moncash-{route}
// e.g. POST https://.../moncash-createPayment
export const moncash = functions
  .region('us-central1')
  .runWith({ memory: '256MB', timeoutSeconds: 60 })
  .https.onRequest(app);

// ─── Portal-only: save project credentials (write-only from the portal) ───────
// This function is called by the developer portal when a developer saves their
// MonCash credentials. It encrypts them before storing in Firestore.
// Authentication: Firebase ID token in Authorization header.
export const saveProjectCredentials = functions
  .region('us-central1')
  .https.onCall(async (data: any, context: functions.https.CallableContext) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'Must be signed in.',
      );
    }

    const { projectKey, clientId, clientSecret, environment, name } = data as {
      projectKey: string;
      clientId: string;
      clientSecret: string;
      environment: 'live' | 'sandbox';
      name: string;
    };

    if (!projectKey || !clientId || !clientSecret || !environment || !name) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Missing required fields.',
      );
    }

    // Verify this user owns the project
    const db = admin.firestore();
    const snap = await db.collection('projects').doc(projectKey).get();
    if (snap.exists && (snap.data() as { ownerId: string }).ownerId !== context.auth.uid) {
      throw new functions.https.HttpsError(
        'permission-denied',
        'You do not own this project.',
      );
    }

    const { encrypt } = await import('./services/encryption');

    await db.collection('projects').doc(projectKey).set(
      {
        ownerId: context.auth.uid,
        name,
        clientIdEncrypted: encrypt(clientId),
        clientSecretEncrypted: encrypt(clientSecret),
        environment,
        active: true,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true },
    );

    return { success: true };
  });

// ─── Portal-only: create a new project key ────────────────────────────────────
export const createProject = functions
  .region('us-central1')
  .https.onCall(async (data: any, context: functions.https.CallableContext) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Must be signed in.');
    }

    const { name, environment } = data as {
      name: string;
      environment: 'live' | 'sandbox';
    };

    if (!name || !environment) {
      throw new functions.https.HttpsError('invalid-argument', 'name and environment are required.');
    }

    const prefix = environment === 'live' ? 'pk_live_' : 'pk_sandbox_';
    const random = admin.firestore().collection('_').doc().id; // 20-char random Firestore ID
    const projectKey = `${prefix}${random}`;

    const db = admin.firestore();
    await db.collection('projects').doc(projectKey).set({
      projectKey,
      ownerId: context.auth.uid,
      name,
      clientIdEncrypted: '',
      clientSecretEncrypted: '',
      environment,
      active: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Ensure user record exists
    await db.collection('users').doc(context.auth.uid).set(
      { plan: 'free', email: context.auth.token.email ?? '' },
      { merge: true },
    );

    return { projectKey };
  });
