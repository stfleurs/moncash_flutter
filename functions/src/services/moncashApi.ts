import axios, { AxiosInstance } from 'axios';
import * as admin from 'firebase-admin';
import { decrypt } from './encryption';

const TIMEOUT_MS = parseInt(process.env.MONCASH_TIMEOUT_MS ?? '15000', 10);

/** A cached MonCash bearer token stored in Firestore. */
interface CachedToken {
  accessToken: string;
  expiresAt: admin.firestore.Timestamp;
}

/** Credentials decrypted at runtime — never stored in plaintext. */
export interface MoncashCredentials {
  clientId: string;
  clientSecret: string;
  environment: 'live' | 'sandbox';
}

function getApiHost(env: 'live' | 'sandbox'): string {
  return env === 'live'
    ? 'https://moncashbutton.digicelgroup.com/Api'
    : 'https://sandbox.moncashbutton.digicelgroup.com/Api';
}

/**
 * Fetches a valid MonCash bearer token, using Firestore as a cache layer.
 * Tokens expire in ~60 seconds; we refresh 10 seconds early.
 */
export async function getBearerToken(
  db: admin.firestore.Firestore,
  projectKey: string,
  creds: MoncashCredentials,
): Promise<string> {
  const tokenRef = db.collection('tokens').doc(projectKey);
  const snap = await tokenRef.get();

  if (snap.exists) {
    const cached = snap.data() as CachedToken;
    const expiresAt = cached.expiresAt.toDate();
    const refreshAt = new Date(expiresAt.getTime() - 10_000); // 10s buffer
    if (new Date() < refreshAt) {
      return cached.accessToken;
    }
  }

  // Token missing or expired — fetch a new one
  const apiHost = getApiHost(creds.environment);
  const basicAuth = Buffer.from(
    `${creds.clientId}:${creds.clientSecret}`,
  ).toString('base64');

  const response = await axios.post(
    `${apiHost}/oauth/token`,
    'scope=read,write&grant_type=client_credentials',
    {
      headers: {
        Authorization: `Basic ${basicAuth}`,
        Accept: 'application/json',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      timeout: TIMEOUT_MS,
    },
  );

  const token: string = response.data.access_token;
  const expiresInSeconds: number = response.data.expires_in ?? 59;

  const expiresAt = new Date(Date.now() + expiresInSeconds * 1000);
  await tokenRef.set({
    accessToken: token,
    expiresAt: admin.firestore.Timestamp.fromDate(expiresAt),
  } satisfies CachedToken);

  return token;
}

/** Creates an Axios instance pre-configured for MonCash API calls. */
export function createMoncashClient(
  bearerToken: string,
  environment: 'live' | 'sandbox',
): AxiosInstance {
  return axios.create({
    baseURL: getApiHost(environment),
    timeout: TIMEOUT_MS,
    headers: {
      Authorization: `Bearer ${bearerToken}`,
      Accept: 'application/json',
      'Content-Type': 'application/json',
    },
  });
}

/**
 * Decrypts stored credentials from a Firestore project document.
 * The decrypted values exist only in memory during this function invocation.
 */
export function decryptCredentials(raw: {
  clientIdEncrypted: string;
  clientSecretEncrypted: string;
  environment: 'live' | 'sandbox';
}): MoncashCredentials {
  return {
    clientId: decrypt(raw.clientIdEncrypted),
    clientSecret: decrypt(raw.clientSecretEncrypted),
    environment: raw.environment,
  };
}
