import * as admin from 'firebase-admin';

/** A MonCash developer project stored in Firestore. */
export interface Project {
  /** Firestore document ID = the projectKey (e.g. pk_live_xxx). */
  projectKey: string;

  /** Firebase Auth UID of the project owner. */
  ownerId: string;

  /** Human-readable project name. */
  name: string;

  /** AES-256 encrypted MonCash clientId. */
  clientIdEncrypted: string;

  /** AES-256 encrypted MonCash clientSecret. */
  clientSecretEncrypted: string;

  /** Target MonCash environment. */
  environment: 'live' | 'sandbox';

  /** Whether this project is active (not suspended/deleted). */
  active: boolean;

  createdAt: admin.firestore.Timestamp;
  lastRequestAt?: admin.firestore.Timestamp;
}

/** Billing plan limits. */
export const PLAN_LIMITS: Record<string, number> = {
  free: 50,
  starter: 500,
  growth: 5000,
  business: Infinity,
};

/** A developer user record stored in Firestore. */
export interface PlatformUser {
  email: string;
  plan: 'free' | 'starter' | 'growth' | 'business';
  createdAt: admin.firestore.Timestamp;
}
