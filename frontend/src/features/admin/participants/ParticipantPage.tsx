import { Link, useParams } from 'react-router';
import { useReadParty } from '@/api/generated/endpoints/configuration/configuration';
import { Page } from '@/components/shell/Page';
import { Badge } from '@/components/ui/Badge';
import { Card, CardHeader } from '@/components/ui/Card';
import { IdValue } from '@/components/ui/CopyButton';
import { Icon } from '@/components/ui/Icon';
import { Banner, KeyValue } from '@/components/ui/Layout';
import { KpiSkeleton } from '@/components/ui/Skeleton';
import { ErrorState } from '@/components/ui/States';
import { usePermission } from '@/features/auth/authContext';
import { shortId } from '@/lib/format';
import { AccountList } from './AccountList';

function QuickLink({ to, icon, title, description }: { to: string; icon: 'description' | 'account_balance_wallet' | 'payments'; title: string; description: string }) {
  return (
    <Link to={to} className="flex items-start gap-3 rounded-md border border-outline-variant px-4 py-3 hover:bg-surface-container-low">
      <Icon name={icon} className="mt-0.5 text-primary" />
      <span className="min-w-0 flex-1">
        <span className="block font-label text-label-lg text-on-surface">{title}</span>
        <span className="block text-body-sm text-on-surface-variant">{description}</span>
      </span>
      <Icon name="chevron_right" className="text-on-surface-variant" />
    </Link>
  );
}

/** One participant (GET /v1/parties/{id}): status, payout eligibility and its ledger accounts. */
export function ParticipantPage() {
  const { id = '' } = useParams();
  const party = useReadParty(id);
  const canReadReports = usePermission('readBalancesAndPayouts');
  const name = party.data?.name ?? `Party ${shortId(id)}`;

  return (
    <Page title={name} breadcrumbs={[{ label: 'Participants', to: '/admin?section=participants' }, { label: name }]}>
      {party.isPending ? (
        <div className="grid gap-5 xl:grid-cols-12"><KpiSkeleton className="xl:col-span-7" /><KpiSkeleton className="xl:col-span-5" /></div>
      ) : party.isError ? (
        <Card><ErrorState error={party.error} onRetry={() => void party.refetch()} /></Card>
      ) : (
        <div className="grid grid-cols-12 gap-5">
          <div className="col-span-12 flex flex-col gap-5 xl:col-span-7">
            <Card className="p-5 sm:p-6">
              <div className="flex flex-wrap items-center gap-2">
                <Badge tone={party.data.status === 'Active' ? 'success' : 'neutral'}>{party.data.status}</Badge>
                {party.data.payoutEligible ? <Badge tone="success" icon="payments">Payout eligible</Badge> : <Badge>Not paid out by clearing</Badge>}
              </div>
              <dl className="mt-5 grid gap-4 sm:grid-cols-2">
                <KeyValue label="Legal name">{party.data.name}</KeyValue>
                <KeyValue label="Party ID"><IdValue value={party.data.id} /></KeyValue>
              </dl>
              <p className="mt-5 text-body-md text-on-surface-variant">
                {party.data.payoutEligible
                  ? 'Available payable balances of this participant are included in the daily clearing batch of each currency.'
                  : 'This participant’s payables (for example a processor’s fees) are settled outside the clearing batches.'}
              </p>
            </Card>
            <Card className="overflow-hidden">
              <CardHeader title="Ledger accounts" description="Created at registration: a payable and an escrow account in every supported currency." />
              <div className="px-5 pb-5"><AccountList partyId={party.data.id} /></div>
            </Card>
          </div>
          <div className="col-span-12 flex flex-col gap-5 xl:col-span-5">
            {canReadReports && (
              <Card className="p-5">
                <h2 className="font-title text-title-lg text-on-surface">Reports for this participant</h2>
                <div className="mt-4 flex flex-col gap-3">
                  <QuickLink to={`/reports?type=payee-statement&partyId=${party.data.id}`} icon="description" title="Payee statement" description="Allocations, refunds, escrow movements, reservations and payouts." />
                  <QuickLink to={`/reports?type=account-balances&partyId=${party.data.id}`} icon="account_balance_wallet" title="Account balances" description="Balance, reserved and available amount per account." />
                  <QuickLink to={`/reports?type=payout-instructions&partyId=${party.data.id}`} icon="payments" title="Payout instructions" description="Instructions in clearing batches and their paid amounts." />
                </div>
              </Card>
            )}
            <Banner title="Sign-in access">
              <p className="mt-1">Registering a participant does not create a login. A payee identity bound to this party ID sees only this participant’s allocations, holds and statements.</p>
            </Banner>
          </div>
        </div>
      )}
    </Page>
  );
}
