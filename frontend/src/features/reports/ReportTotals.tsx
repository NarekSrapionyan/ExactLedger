import type { ReportResponse } from '@/api/generated/model';
import { Badge } from '@/components/ui/Badge';
import { Card } from '@/components/ui/Card';
import { Money } from '@/components/ui/Money';
import { isZeroAmount } from '@/lib/money';
import { MONEY_COLUMNS } from './reportData';
import { columnLabel } from './reportKinds';

/**
 * Totals per currency, computed by the backend over the whole filtered report (not just this
 * page). Currencies are never combined; each gets its own card.
 */
export function ReportTotals({ report, kind }: { report: ReportResponse; kind: string }) {
  if (report.totals.length === 0) return null;
  return (
    <div className={report.totals.length > 1 ? 'grid gap-5 xl:grid-cols-2' : 'grid gap-5'}>
      {report.totals.map((total) => {
        const entries = Object.entries(total.amounts).filter(([column]) => MONEY_COLUMNS.has(column));
        const difference = total.amounts.difference;
        const balanced = kind === 'trial-balance' && difference !== undefined ? isZeroAmount(difference) : null;
        return (
          <Card key={total.currency} className="p-5 sm:p-6">
            <div className="flex items-start justify-between gap-3">
              <h2 className="font-title text-title-lg text-on-surface">
                {kind === 'trial-balance' ? 'Trial balance' : 'Totals'} ({total.currency})
              </h2>
              {balanced !== null && (balanced ? <Badge tone="success" icon="check_circle">Balanced</Badge> : <Badge tone="error" icon="error">Not balanced</Badge>)}
            </div>
            <dl className="mt-4 grid grid-cols-1 gap-x-10 gap-y-4 sm:grid-cols-2 lg:grid-cols-3 2xl:grid-cols-4">
              {entries.map(([column, amount]) => (
                <div key={column}>
                  <dt className="font-label text-label-md text-on-surface-variant">{kind === 'trial-balance' && column !== 'difference' ? `Total ${column}s` : columnLabel(column)}</dt>
                  <dd className="mt-1"><Money value={{ amount, currency: total.currency }} size={kind === 'trial-balance' && column !== 'difference' ? 'headline-md' : 'title-md'} /></dd>
                </div>
              ))}
            </dl>
          </Card>
        );
      })}
    </div>
  );
}
