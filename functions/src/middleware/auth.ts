import * as admin from 'firebase-admin';
import { Request, Response, NextFunction } from 'express';
import { Project, PlatformUser, PLAN_LIMITS } from '../models/project';
import { incrementUsage } from '../models/usage';
import { decryptCredentials, MoncashCredentials } from '../services/moncashApi';

export interface AuthenticatedRequest extends Request {
  projectKey: string;
  project: Project;
  credentials: MoncashCredentials;
}

/**
 * Express middleware that:
 * 1. Reads `X-Project-Key` header.
 * 2. Validates the project exists and is active in Firestore.
 * 3. Checks the owner's plan quota for the current month.
 * 4. Atomically increments usage.
 * 5. Decrypts credentials into memory and attaches to the request.
 */
export async function projectAuthMiddleware(
  req: Request,
  res: Response,
  next: NextFunction,
): Promise<void> {
  const db = admin.firestore();
  const projectKey = req.headers['x-project-key'] as string | undefined;

  if (!projectKey) {
    res.status(401).json({
      error: 'Unauthorized',
      message: 'Missing X-Project-Key header.',
    });
    return;
  }

  // 1. Load project
  const projectSnap = await db.collection('projects').doc(projectKey).get();
  if (!projectSnap.exists) {
    res.status(401).json({
      error: 'Unauthorized',
      message: 'Invalid project key.',
    });
    return;
  }

  const project = projectSnap.data() as Project;

  if (!project.active) {
    res.status(403).json({
      error: 'Forbidden',
      message: 'This project has been suspended. Visit https://moncash.dev/dashboard',
    });
    return;
  }

  const isSandbox = project.environment === 'sandbox';

  // 1. Soft Rate Limiting for Sandbox (prevent rapid scripting)
  if (isSandbox) {
    const lastAt = project.lastRequestAt?.toDate()?.getTime() ?? 0;
    const now = Date.now();
    if (now - lastAt < 500) { // 500ms throttle
      res.status(429).json({
        error: 'Throttled',
        message: 'Sandbox rate limit exceeded. Please wait 500ms between requests.',
      });
      return;
    }
    // Update lastAt for throttling (non-critical, so we don't await)
    projectSnap.ref.update({ lastRequestAt: admin.firestore.FieldValue.serverTimestamp() });
  }

  // 2. Quota Check (Only for Live projects)
  let currentUsage = 0;
  if (!isSandbox) {
    const userSnap = await db.collection('users').doc(project.ownerId).get();
    const user = userSnap.data() as PlatformUser | undefined;
    const plan = user?.plan ?? 'free';
    const limit = PLAN_LIMITS[plan] ?? PLAN_LIMITS['free'];

    currentUsage = await incrementUsage(db, projectKey);

    if (currentUsage > limit) {
      res.status(429).json({
        error: 'QuotaExceeded',
        message: `Monthly quota exceeded for plan "${plan}".`,
        plan,
        limit,
        current: currentUsage,
        upgradeUrl: 'https://moncash.dev/billing',
      });
      return;
    }
  }

  // Structured request logging
  console.log(JSON.stringify({
    severity: 'INFO',
    message: `API Request: ${req.path}`,
    projectKey,
    environment: project.environment,
    endpoint: req.path,
    usage: currentUsage,
    timestamp: new Date().toISOString(),
  }));

  // 4. Decrypt credentials into memory
  const credentials = decryptCredentials({
    clientIdEncrypted: project.clientIdEncrypted,
    clientSecretEncrypted: project.clientSecretEncrypted,
    environment: project.environment,
  });

  // 5. Attach to request
  const authReq = req as AuthenticatedRequest;
  authReq.projectKey = projectKey;
  authReq.project = project;
  authReq.credentials = credentials;

  next();
}
