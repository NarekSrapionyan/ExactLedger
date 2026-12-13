import { Link } from 'react-router';
import { usePartyName } from '@/api/names';
import { useAuth, usePermission } from '@/features/auth/authContext';
import { shortId } from '@/lib/format';

/**
 * A participant's name (GET /v1/parties/names). The API returns only the names a role may see:
 * all of them for Finance, Admin and Auditor, the parties of their settlements for an Integrator,
 * and their own party for a payee, who sees "You". Hidden names keep the short party ID.
 */
export function PartyName({ partyId }: { partyId: string | null | undefined }) {
  const identity = useAuth().session?.identity;
  const own = Boolean(identity && partyId === identity.partyId);
  const name = usePartyName(partyId, !own);
  if (!partyId) {
    return <span>Platform</span>;
  }
  if (own && identity) {
    return <span title={partyId}>You ({identity.username})</span>;
  }
  if (name.data) {
    return <span title={`${name.data} · ${partyId}`}>{name.data}</span>;
  }
  return (
    <span title={partyId} className="tnum">
      Party {shortId(partyId)}
    </span>
  );
}

/** The participant's name, linked to its detail page for roles that can read participants. */
export function PartyLink({ partyId }: { partyId: string | null | undefined }) {
  const canRead = usePermission('readConfiguration');
  if (!partyId || !canRead) {
    return <PartyName partyId={partyId} />;
  }
  return (
    <Link to={`/admin/participants/${partyId}`} className="text-primary hover:underline" onClick={(event) => event.stopPropagation()}>
      <PartyName partyId={partyId} />
    </Link>
  );
}
