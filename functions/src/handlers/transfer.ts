import * as admin from 'firebase-admin';
import { Request, Response } from 'express';
import { AuthenticatedRequest } from '../middleware/auth';
import { getBearerToken, createMoncashClient } from '../services/moncashApi';
import { handleMoncashError } from './payment';

export async function payout(req: Request, res: Response): Promise<void> {
  const { credentials, projectKey } = req as AuthenticatedRequest;
  const { receiver, amount, desc, reference } = req.body;

  if (!receiver) { res.status(400).json({ error: 'receiver is required.' }); return; }
  if (typeof amount !== 'number' || amount <= 0) { res.status(400).json({ error: 'amount must be a positive number.' }); return; }
  if (!reference) { res.status(400).json({ error: 'reference is required.' }); return; }

  try {
    const db = admin.firestore();
    const token = await getBearerToken(db, projectKey, credentials);
    const client = createMoncashClient(token, credentials.environment);

    const response = await client.post('/v1/Transfert', { receiver, amount, desc: desc ?? '', reference });
    res.status(response.status).json(response.data);
  } catch (err) {
    handleMoncashError(err, res);
  }
}

export async function getPayoutStatus(req: Request, res: Response): Promise<void> {
  const { credentials, projectKey } = req as AuthenticatedRequest;
  const { reference } = req.body;

  if (!reference) { res.status(400).json({ error: 'reference is required.' }); return; }

  try {
    const db = admin.firestore();
    const token = await getBearerToken(db, projectKey, credentials);
    const client = createMoncashClient(token, credentials.environment);

    const response = await client.post('/v1/PrefundedTransactionStatus', { reference });
    res.status(response.status).json(response.data);
  } catch (err) {
    handleMoncashError(err, res);
  }
}
