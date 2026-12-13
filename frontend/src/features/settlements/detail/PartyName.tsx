import { Link } from 'react-router';
import { useReadParty } from '@/api/generated/endpoints/configuration/configuration';
import { useAuth, usePermission } from '@/features/auth/authContext';
import { shortId } from '@/lib/format';

/**
 * A participant's name. Only Admin and Auditor may read parties (GET /v1/parties/{id}); other
 * roles see the short party ID, which is all the settlement API returns to them; a payee sees
 * "You" for their own party.
 */
export function PartyName({ partyId }: { partyId: string | null | undefined }) {
  const canRead = usePermission('readConfiguration');
  const identity = useAuth().session?.identity;
  const party = useReadParty(partyId ?? '', { query: { enabled: canRead && Boolean(partyId), staleTime: 5 * 60_000 } });
  if (!partyId) {
    return <span>Platform</span>;
  }
  if (identity && partyId === identity.partyId) {
    return <span title={partyId}>You ({identity.username})</span>;
  }
  if (party.data) {
    return <span title={partyId}>{party.data.name}</span>;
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
