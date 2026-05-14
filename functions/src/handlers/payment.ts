import * as admin from 'firebase-admin';
import { Request, Response } from 'express';
import { AuthenticatedRequest } from '../middleware/auth';
import { getBearerToken, createMoncashClient } from '../services/moncashApi';

export async function createPayment(req: Request, res: Response): Promise<void> {
  const { credentials, projectKey } = req as AuthenticatedRequest;
  const { amount, orderId } = req.body;

  if (typeof amount !== 'number' || amount <= 0) {
    res.status(400).json({ error: 'amount must be a positive number.' });
    return;
  }
  if (!orderId || typeof orderId !== 'string') {
    res.status(400).json({ error: 'orderId must be a non-empty string.' });
    return;
  }

  try {
    const db = admin.firestore();
    const token = await getBearerToken(db, projectKey, credentials);
    const client = createMoncashClient(token, credentials.environment);

    const response = await client.post('/v1/CreatePayment', { amount, orderId });
    res.status(response.status).json(response.data);
  } catch (err: unknown) {
    handleMoncashError(err, res);
  }
}

export async function getPaymentByTransactionId(req: Request, res: Response): Promise<void> {
  const { credentials, projectKey } = req as AuthenticatedRequest;
  const { transactionId } = req.body;

  if (!transactionId) {
    res.status(400).json({ error: 'transactionId is required.' });
    return;
  }

  try {
    const db = admin.firestore();
    const token = await getBearerToken(db, projectKey, credentials);
    const client = createMoncashClient(token, credentials.environment);

    const response = await client.post('/v1/RetrieveTransactionPayment', { transactionId });
    res.status(response.status).json(response.data);
  } catch (err: unknown) {
    handleMoncashError(err, res);
  }
}

export async function getPaymentByOrderId(req: Request, res: Response): Promise<void> {
  const { credentials, projectKey } = req as AuthenticatedRequest;
  const { orderId } = req.body;

  if (!orderId) {
    res.status(400).json({ error: 'orderId is required.' });
    return;
  }

  try {
    const db = admin.firestore();
    const token = await getBearerToken(db, projectKey, credentials);
    const client = createMoncashClient(token, credentials.environment);

    const response = await client.post('/v1/RetrieveOrderPayment', { orderId });
    res.status(response.status).json(response.data);
  } catch (err: unknown) {
    handleMoncashError(err, res);
  }
}

// Shared error handler that forwards MonCash error structure
export function handleMoncashError(err: unknown, res: Response): void {
  if (typeof err === 'object' && err !== null && 'response' in err) {
    const axiosErr = err as { response?: { status: number; data: unknown } };
    if (axiosErr.response) {
      res.status(axiosErr.response.status).json(axiosErr.response.data);
      return;
    }
  }
  console.error('[MonCash Platform Error]', err);
  res.status(500).json({
    error: 'InternalError',
    message: 'An unexpected error occurred. Please try again.',
  });
}
