import * as admin from 'firebase-admin';

/** Monthly usage tracking document.
 *
 * Stored at: /usage/{projectKey}/{YYYY-MM}
 */
export interface MonthlyUsage {
  count: number;
  lastUpdated: admin.firestore.Timestamp;
}

/** Returns the current month key in "YYYY-MM" format (UTC). */
export function currentMonthKey(): string {
  const now = new Date();
  const year = now.getUTCFullYear();
  const month = String(now.getUTCMonth() + 1).padStart(2, '0');
  return `${year}-${month}`;
}

/** Atomically increments the usage counter for a project.
 *
 * Returns the NEW count after incrementing.
 */
export async function incrementUsage(
  db: admin.firestore.Firestore,
  projectKey: string,
): Promise<number> {
  const monthKey = currentMonthKey();
  const ref = db
    .collection('usage')
    .doc(projectKey)
    .collection('months')
    .doc(monthKey);

  const result = await db.runTransaction(async (tx: admin.firestore.Transaction) => {
    const snap = await tx.get(ref);
    const current = snap.exists ? (snap.data() as MonthlyUsage).count : 0;
    const next = current + 1;
    tx.set(
      ref,
      {
        count: next,
        lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
      } satisfies Partial<MonthlyUsage>,
      { merge: true },
    );
    return next;
  });

  return result;
}

/** Returns the current month's call count for a project. */
export async function getUsageCount(
  db: admin.firestore.Firestore,
  projectKey: string,
): Promise<number> {
  const ref = db
    .collection('usage')
    .doc(projectKey)
    .collection('months')
    .doc(currentMonthKey());
  const snap = await ref.get();
  return snap.exists ? (snap.data() as MonthlyUsage).count : 0;
}
