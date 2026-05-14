import * as admin from 'firebase-admin';
import { Request, Response } from 'express';
import { AuthenticatedRequest } from '../middleware/auth';
import { getBearerToken, createMoncashClient } from '../services/moncashApi';
import { handleMoncashError } from './payment';

export async function getBalance(req: Request, res: Response): Promise<void> {
  const { credentials, projectKey } = req as AuthenticatedRequest;

  try {
    const db = admin.firestore();
    const token = await getBearerToken(db, projectKey, credentials);
    const client = createMoncashClient(token, credentials.environment);

    const response = await client.get('/v1/PrefundedBalance');
    res.status(response.status).json(response.data);
  } catch (err) {
    handleMoncashError(err, res);
  }
}
