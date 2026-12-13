import { Link } from 'react-router';
import { Badge } from '@/components/ui/Badge';
import { Card, CardHeader } from '@/components/ui/Card';
import { cn } from '@/lib/cn';
import { formatDate } from '@/lib/format';

export interface VersionSummary {
  id: string;
  version: number | string;
  effectiveFrom: string;
  effectiveTo: string;
  publishedAtUtc: string | null;
}

/** Every version of one stable profile or rule, newest first; the open version is highlighted. */
export function VersionHistory({ versions, currentId, basePath }: { versions: readonly VersionSummary[]; currentId: string; basePath: string }) {
  const sorted = [...versions].sort((a, b) => Number(b.version) - Number(a.version));
  return (
    <Card className="overflow-hidden">
      <CardHeader title="Version history" description="Published versions never change; trades use the version effective at their time." />
      <ul className="divide-y divide-outline-variant border-t border-outline-variant">
        {sorted.map((version) => (
          <li key={version.id}>
            <Link
              to={`${basePath}/${version.id}/view`}
              aria-current={version.id === currentId ? 'page' : undefined}
              className={cn('flex items-center justify-between gap-3 px-5 py-3 hover:bg-surface-container-low', version.id === currentId && 'bg-primary-container')}
            >
              <span className="min-w-0">
                <span className="block font-mono text-mono-md text-on-surface">v{String(version.version)}</span>
                <span className="block text-body-sm text-on-surface-variant tnum">{formatDate(version.effectiveFrom)} – {formatDate(version.effectiveTo)}</span>
              </span>
              {version.publishedAtUtc ? <Badge>Published</Badge> : <Badge tone="warning">Draft</Badge>}
            </Link>
          </li>
        ))}
      </ul>
    </Card>
  );
}
