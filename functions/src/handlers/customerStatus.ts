import * as admin from 'firebase-admin';
import { Request, Response } from 'express';
import { AuthenticatedRequest } from '../middleware/auth';
import { getBearerToken, createMoncashClient } from '../services/moncashApi';
import { handleMoncashError } from './payment';

export async function checkCustomerStatus(req: Request, res: Response): Promise<void> {
  const { credentials, projectKey } = req as AuthenticatedRequest;
  const { account } = req.body;

  if (!account) {
    res.status(400).json({ error: 'account is required.' });
    return;
  }

  try {
    const db = admin.firestore();
    const token = await getBearerToken(db, projectKey, credentials);
    const client = createMoncashClient(token, credentials.environment);

    const response = await client.post('/v1/CustomerStatus', { account });
    res.status(response.status).json(response.data);
  } catch (err) {
    handleMoncashError(err, res);
  }
}
