import { isGuid, useUserName } from '@/api/names';
import { usePermission } from '@/features/auth/authContext';
import { shortId } from '@/lib/format';

/**
 * A user's name for audit readers (GET /v1/users/names). Other roles, unknown users and
 * non-user actors (such as the scheduler) keep the raw value, shortened when it is an ID.
 */
export function UserName({ userId, fallback = 'user' }: { userId: string; fallback?: string }) {
  const canRead = usePermission('readAudit');
  const name = useUserName(userId, canRead);
  if (name.data) {
    return <span title={userId}>{name.data}</span>;
  }
  return isGuid(userId) ? (
    <span title={userId} className="font-mono text-mono-md">{fallback ? `${fallback} ${shortId(userId)}` : shortId(userId)}</span>
  ) : (
    <span className="font-mono text-mono-md">{userId}</span>
  );
}
