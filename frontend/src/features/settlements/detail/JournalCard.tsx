import { useGetV1SettlementsIdReplay } from '@/api/generated/endpoints/settlements/settlements';
import type { FullSettlementResponse } from '@/api/generated/model';
import { Badge } from '@/components/ui/Badge';
import { Card } from '@/components/ui/Card';
import { CopyButton, IdValue } from '@/components/ui/CopyButton';
import { KeyValue, Mono } from '@/components/ui/Layout';
import { Spinner } from '@/components/ui/Spinner';
import { formatMoneyValue } from '@/lib/money';

function shortHash(hash: string): string {
  return hash.length > 12 ? `${hash.slice(0, 4)}…${hash.slice(-4)}` : hash;
}

/**
 * Journal reference and verification. "Verified" means the backend re-ran the stored input and
 * configuration and reproduced the same result hash (GET /v1/settlements/{id}/replay).
 */
export function JournalCard({ settlement }: { settlement: FullSettlementResponse }) {
  const replay = useGetV1SettlementsIdReplay(settlement.id, { query: { staleTime: 5 * 60_000 } });
  return (
    <Card className="p-5">
      <h2 className="font-title text-title-lg text-on-surface">Journal reference &amp; verification</h2>
      <dl className="mt-4 flex flex-col gap-4">
        <KeyValue label="Settlement ID">
          <IdValue value={settlement.id} />
        </KeyValue>
        <KeyValue label="Journal ID">
          <IdValue value={settlement.journalEntryId} />
        </KeyValue>
        <KeyValue label="Balance check">
          Clearing debit {formatMoneyValue(settlement.input.gross)} = credits across {settlement.allocations.length} allocations
        </KeyValue>
        <KeyValue label="Result hash">
          <span className="flex flex-wrap items-center gap-2">
            <Mono title={settlement.resultHash}>{shortHash(settlement.resultHash)}</Mono>
            <CopyButton value={settlement.resultHash} label="Copy result hash" className="-ml-1.5" />
            {replay.isPending ? (
              <Spinner size={14} className="text-on-surface-variant" />
            ) : replay.data?.matches ? (
              <Badge tone="success" icon="verified">Verified</Badge>
            ) : (
              <Badge tone="error" icon="error">{replay.isError ? 'Not checked' : 'Mismatch'}</Badge>
            )}
          </span>
        </KeyValue>
      </dl>
    </Card>
  );
}
