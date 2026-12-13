import { useGetV1DeductionTypes, useGetV1Regions } from '@/api/generated/endpoints/configuration/configuration';
import { QueryView } from '@/components/QueryView';
import { Card, CardHeader } from '@/components/ui/Card';
import { Mono } from '@/components/ui/Layout';
import { EmptyState } from '@/components/ui/States';
import { AddCodeForm } from './AddCodeForm';

/** The taxonomy rules refer to: regions and deduction types. Entries are added, never edited. */
export function TaxonomySection({ canManage }: { canManage: boolean }) {
  const regions = useGetV1Regions();
  const types = useGetV1DeductionTypes();

  return (
    <div className="grid gap-5 xl:grid-cols-2">
      <Card className="overflow-hidden">
        <CardHeader title="Regions" description="Trades name a region; its published rules decide the regional deductions." />
        {canManage && <div className="border-t border-outline-variant px-5 py-4"><AddCodeForm kind="region" /></div>}
        <QueryView query={regions} isEmpty={(data) => data.length === 0} empty={<EmptyState icon="public" title="No regions" />}>
          {(data) => (
            <ul className="divide-y divide-outline-variant border-t border-outline-variant">
              {data.map((region) => (
                <li key={region.code} className="flex items-center justify-between gap-4 px-5 py-3">
                  <Mono>{region.code}</Mono>
                  <span className="text-right text-body-md text-on-surface-variant">{region.name}</span>
                </li>
              ))}
            </ul>
          )}
        </QueryView>
      </Card>
      <Card className="overflow-hidden">
        <CardHeader title="Deduction types" description="Kinds of regional deduction, such as a levy or withholding." />
        {canManage && <div className="border-t border-outline-variant px-5 py-4"><AddCodeForm kind="deduction-type" /></div>}
        <QueryView query={types} isEmpty={(data) => data.length === 0} empty={<EmptyState icon="category" title="No deduction types" />}>
          {(data) => (
            <ul className="divide-y divide-outline-variant border-t border-outline-variant">
              {data.map((type) => (
                <li key={type.code} className="px-5 py-3">
                  <div className="flex items-center justify-between gap-4">
                    <Mono>{type.code}</Mono>
                    <span className="text-right text-body-md text-on-surface">{type.name}</span>
                  </div>
                  {type.description && <p className="mt-1 text-body-sm text-on-surface-variant">{type.description}</p>}
                </li>
              ))}
            </ul>
          )}
        </QueryView>
      </Card>
    </div>
  );
}
