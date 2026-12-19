import type { ReactNode } from 'react';
import { Link } from 'react-router';
import type { FullSettlementResponse } from '@/api/generated/model';
import { Badge } from '@/components/ui/Badge';
import { Card } from '@/components/ui/Card';
import { KeyValue, Mono } from '@/components/ui/Layout';
import { usePermission } from '@/features/auth/authContext';
import { formatRateUnits } from '@/lib/format';

/** A version tag, linked to its read-only page for roles that can read configuration. */
function VersionTag({ to, children }: { to: string; children: ReactNode }) {
  const canRead = usePermission('readConfiguration');
  return canRead ? (
    <Link to={to} className="font-mono text-mono-md text-primary hover:underline">{children}</Link>
  ) : (
    <Mono>{children}</Mono>
  );
}

/** The immutable configuration versions captured in the settlement snapshot. */
export function ConfigurationCard({ settlement }: { settlement: FullSettlementResponse }) {
  const { profile, rules, regionalOutcome, currencyReferenceVersion, roundingPolicyVersion, calculationPolicyVersion } = settlement.snapshot;
  return (
    <Card className="p-5">
      <h2 className="font-title text-title-lg text-on-surface">Applied configuration versions</h2>
      <dl className="mt-4 flex flex-col gap-4">
        <KeyValue label="Fee profile">
          <span className="flex flex-wrap items-center gap-2">
            <VersionTag to={`/admin/profiles/${profile.id}/view`}>{profile.content.corporateCode} v{String(profile.content.version)}</VersionTag>
            <Badge>{profile.publishedAtUtc ? 'Published' : 'Draft'}</Badge>
          </span>
        </KeyValue>
        {rules.length === 0 ? (
          <KeyValue label="Regional rule">
            <span className="flex flex-wrap items-center gap-2">
              <Mono>{settlement.input.regionCode}</Mono>
              <Badge>{regionalOutcome === 'NO_DEDUCTION' ? 'No deduction' : regionalOutcome}</Badge>
            </span>
          </KeyValue>
        ) : (
          rules.map((rule) => (
            <KeyValue key={rule.id} label="Regional rule">
              <span className="flex flex-wrap items-center gap-2">
                <VersionTag to={`/admin/rules/${rule.id}/view`}>{rule.content.regionCode}-{rule.content.deductionTypeCode} v{String(rule.content.version)}</VersionTag>
                <Badge>{formatRateUnits(rule.content.rateUnits)}</Badge>
              </span>
            </KeyValue>
          ))
        )}
        <KeyValue label="Policy versions">
          <span className="text-body-sm text-on-surface-variant tnum">
            Currency reference v{String(currencyReferenceVersion)} · Rounding v{String(roundingPolicyVersion)} · Calculation v{String(calculationPolicyVersion)}
          </span>
        </KeyValue>
      </dl>
    </Card>
  );
}
