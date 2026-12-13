import { useState } from 'react';
import { Link } from 'react-router';
import { Page } from '@/components/shell/Page';
import { Badge } from '@/components/ui/Badge';
import { Card, CardHeader } from '@/components/ui/Card';
import { Input } from '@/components/ui/Field';
import { Icon } from '@/components/ui/Icon';
import { Banner } from '@/components/ui/Layout';
import { EmptyState } from '@/components/ui/States';
import { useIdentity } from '@/features/auth/authContext';
import { cn } from '@/lib/cn';
import { GLOSSARY, ROLE_GUIDES, WATERFALL, type RoleGuide } from './helpContent';

function GuideCard({ guide, yours }: { guide: RoleGuide; yours: boolean }) {
  return (
    <Card className={cn('flex flex-col p-5', yours && 'border-primary')}>
      <div className="flex items-start justify-between gap-3">
        <span className="flex h-10 w-10 items-center justify-center rounded-full bg-primary-container text-on-primary-container">
          <Icon name={guide.icon} />
        </span>
        {yours && <Badge tone="primary">Your role</Badge>}
      </div>
      <h3 className="mt-3 font-title text-title-md text-on-surface">{guide.title}</h3>
      <p className="mt-1 text-body-md text-on-surface-variant">{guide.summary}</p>
      <ol className="mt-4 flex flex-col gap-2.5">
        {guide.steps.map((step, index) => (
          <li key={step.text} className="flex gap-2.5 text-body-md text-on-surface">
            <span className="flex h-5 w-5 shrink-0 items-center justify-center rounded-full bg-surface-container font-label text-label-sm text-on-surface-variant">{index + 1}</span>
            <span>
              {step.text}
              {step.to && yours && (
                <> <Link to={step.to} className="font-label text-primary hover:underline">{step.link}</Link></>
              )}
            </span>
          </li>
        ))}
      </ol>
    </Card>
  );
}

/** Getting started by role, how a settlement is distributed, daily clearing, and a glossary. */
export function HelpPage() {
  const identity = useIdentity();
  const [search, setSearch] = useState('');
  const guides = [...ROLE_GUIDES].sort((a, b) => Number(identity.roles.includes(b.role)) - Number(identity.roles.includes(a.role)));
  const needle = search.trim().toLowerCase();
  const terms = GLOSSARY.filter((item) => `${item.term} ${item.definition}`.toLowerCase().includes(needle));

  return (
    <Page title="Using ExactLedger">
      <Banner className="mb-6" title="Exact money, calculated by the server">
        <p className="mt-1">Every amount you see was calculated and posted by the backend in exact minor units. The browser never adds, rounds or converts money; it only displays the server’s results.</p>
      </Banner>

      <h2 className="mb-3 font-title text-title-lg text-on-surface">Start here</h2>
      <div className="mb-8 grid gap-5 md:grid-cols-2 xl:grid-cols-3">
        {guides.map((guide) => <GuideCard key={guide.role} guide={guide} yours={identity.roles.includes(guide.role)} />)}
      </div>

      <div className="mb-8 grid gap-5 xl:grid-cols-2">
        <Card className="p-5 sm:p-6">
          <h2 className="font-title text-title-lg text-on-surface">How a trade is distributed</h2>
          <p className="mt-1 text-body-md text-on-surface-variant">The gross amount is split in this order; every step rounds once, and the parts always add up to the gross.</p>
          <ol className="mt-4 flex flex-col gap-3">
            {WATERFALL.map((step, index) => (
              <li key={step.title} className="flex gap-3">
                <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-full bg-primary-container font-label text-label-md text-on-primary-container">{index + 1}</span>
                <span><span className="font-label text-label-lg text-on-surface">{step.title}.</span> <span className="text-body-md text-on-surface-variant">{step.text}</span></span>
              </li>
            ))}
          </ol>
        </Card>
        <Card className="p-5 sm:p-6">
          <h2 className="font-title text-title-lg text-on-surface">The daily clearing cycle</h2>
          <ol className="mt-4 flex flex-col gap-3 text-body-md text-on-surface">
            <li><span className="font-label">1. Prepare.</span> The cut for one currency and business date packages every unbatched posting and reserves each eligible participant’s available payable as a payout instruction. By default the backend prepares it every day at 00:05 UTC; a finance operator can also prepare it.</li>
            <li><span className="font-label">2. Export.</span> The payout file (CSV with a SHA-256 checksum) is generated once and can be downloaded again unchanged.</li>
            <li><span className="font-label">3. Confirm.</span> A simulated bank statement confirms the batch; the payouts post and the reservations become paid.</li>
          </ol>
          <p className="mt-4 text-body-sm text-on-surface-variant">A currency’s next batch can be prepared only after the previous one is confirmed. Refunds are possible only before a settlement is in a batch. By default the backend also releases due escrow holds every minute and before each daily cut.</p>
        </Card>
      </div>

      <Card className="overflow-hidden">
        <CardHeader
          title="Glossary"
          description="The terms used across the ledger."
          action={<Input aria-label="Search the glossary" placeholder="Search terms" value={search} onChange={(event) => setSearch(event.target.value)} className="w-44 sm:w-64" />}
        />
        {terms.length === 0 ? (
          <EmptyState icon="search_off" title="No matching terms" />
        ) : (
          <dl className="grid border-t border-outline-variant sm:grid-cols-2">
            {terms.map((item) => (
              <div key={item.term} className="border-b border-outline-variant px-5 py-4 sm:odd:border-r">
                <dt className="font-label text-label-lg text-on-surface">{item.term}</dt>
                <dd className="mt-1 text-body-md text-on-surface-variant">{item.definition}</dd>
              </div>
            ))}
          </dl>
        )}
      </Card>
    </Page>
  );
}
