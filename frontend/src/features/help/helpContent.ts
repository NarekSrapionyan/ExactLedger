import type { MaterialSymbol } from 'material-symbols';
import type { Role } from '@/lib/roles';

export interface RoleGuide {
  role: Role;
  title: string;
  icon: MaterialSymbol;
  summary: string;
  steps: Array<{ text: string; to?: string; link?: string }>;
}

/** What each role does in ExactLedger, with links to the pages for each task. */
export const ROLE_GUIDES: readonly RoleGuide[] = [
  {
    role: 'Integrator',
    title: 'Integrator',
    icon: 'integration_instructions',
    summary: 'Submits the marketplace’s captured trades and refunds them when an order is cancelled.',
    steps: [
      { text: 'Submit a trade with its gross amount, fee profile, region and beneficiaries.', to: '/settlements/new', link: 'New settlement' },
      { text: 'Open the settlement to see how the backend distributed every cent.', to: '/settlements', link: 'Settlements' },
      { text: 'Refund a settlement in full before it is included in a clearing batch.' },
    ],
  },
  {
    role: 'FinanceOperator',
    title: 'Finance operator',
    icon: 'account_balance',
    summary: 'Runs the money operations: escrow releases, daily clearing and payouts, and the financial reports.',
    steps: [
      { text: 'Check the overview for due holds, batches awaiting confirmation and the trial balance.', to: '/', link: 'Overview' },
      { text: 'Release escrow holds whose hold period has ended; by default the backend also releases them every minute.', to: '/escrow', link: 'Escrow' },
      { text: 'Export the daily batch’s payout file, then confirm it with the bank statement. The batch is prepared automatically at 00:05 UTC by default, or by you.', to: '/clearing', link: 'Clearing & payouts' },
      { text: 'Read and export reports: trial balance, journal register, statements.', to: '/reports', link: 'Reports' },
    ],
  },
  {
    role: 'ConfigurationAdministrator',
    title: 'Configuration administrator',
    icon: 'admin_panel_settings',
    summary: 'Registers participants and maintains the versioned fee profiles and regional rules.',
    steps: [
      { text: 'Register sellers, affiliates and processors; each gets payable and escrow accounts.', to: '/admin?section=participants', link: 'Participants' },
      { text: 'Draft a fee profile, add worked examples, validate and publish it.', to: '/admin?section=profiles', link: 'Fee profiles' },
      { text: 'Publish regional rules for regions with deductions.', to: '/admin?section=rules', link: 'Regional rules' },
    ],
  },
  {
    role: 'Payee',
    title: 'Payee',
    icon: 'storefront',
    summary: 'A seller or affiliate who follows their own allocations, escrow and payouts.',
    steps: [
      { text: 'See what is available, held in escrow and reserved for payout.', to: '/', link: 'Overview' },
      { text: 'Open each settlement to see your share, escrow and payable.', to: '/settlements', link: 'Settlements' },
      { text: 'Download your statement for a period.', to: '/statements', link: 'Statements' },
    ],
  },
  {
    role: 'Auditor',
    title: 'Auditor',
    icon: 'policy',
    summary: 'Reviews everything read-only: settlements and their verification, the ledger, configuration and the audit trail.',
    steps: [
      { text: 'Verify a settlement: its trace, configuration versions and replayed result hash.', to: '/settlements', link: 'Settlements' },
      { text: 'Check the trial balance and the journal register.', to: '/reports', link: 'Reports' },
      { text: 'Follow who did what and when.', to: '/audit', link: 'Audit history' },
    ],
  },
  {
    role: 'Scheduler',
    title: 'Scheduler',
    icon: 'schedule',
    summary: 'The identity of the automatic jobs: by default the backend releases due escrow every minute and prepares the daily batch at 00:05 UTC.',
    steps: [{ text: 'Prepare a batch or release due holds by hand when the automatic schedule is switched off.', to: '/clearing', link: 'Clearing & payouts' }],
  },
];

/** The order in which the backend distributes a trade's gross amount. */
export const WATERFALL: ReadonlyArray<{ title: string; text: string }> = [
  { title: 'Regional deductions', text: 'Published rules of the trade’s region, as a percentage of the gross, in sequence order.' },
  { title: 'Processor fee', text: 'Percentage plus a fixed fee, kept between the profile’s floor and cap.' },
  { title: 'Platform commission', text: 'The profile’s commission rate on the gross.' },
  { title: 'Affiliates', text: 'Each affiliate’s rate on the gross.' },
  { title: 'Seller pool', text: 'What is left goes to one remainder seller, or is split by weight with the largest-remainder method so no cent is lost.' },
  { title: 'Escrow and payable', text: 'The profile’s escrow rate of each share is held for its hold days; the rest is payable now.' },
];

export const GLOSSARY: ReadonlyArray<{ term: string; definition: string }> = [
  { term: 'Settlement', definition: 'The posted result of one trade: the distribution of its gross amount into balanced journal lines. It never changes; a refund adds a reversal.' },
  { term: 'Allocation', definition: 'One line of a settlement: an amount for a beneficiary or platform account (fee, commission, share, escrow, payable).' },
  { term: 'Fee profile', definition: 'A versioned set of commission, processor fee, rounding and escrow terms for one client, corporate code and currency.' },
  { term: 'Regional rule', definition: 'A versioned percentage deduction for trades in a region, such as a levy. All rates in this demo are synthetic.' },
  { term: 'Escrow hold', definition: 'Part of a payee’s share kept back for a number of days. It is released in full to the payee’s payable account when due.' },
  { term: 'Payable', definition: 'Money owed to a participant and available for the next payout batch.' },
  { term: 'Clearing batch', definition: 'The daily cut for one currency: every unbatched posting plus payout instructions for available payables.' },
  { term: 'Payout instruction', definition: 'One payment to one participant in a batch. Its amount is reserved until the bank statement confirms it.' },
  { term: 'Simulated bank statement', definition: 'A synthetic statement that confirms a batch. No real bank or payment service is called.' },
  { term: 'Trial balance', definition: 'Total debits and credits per currency. They are always equal; any difference would show an error.' },
  { term: 'Journal entry', definition: 'A balanced, immutable set of debit and credit lines with a unique reference.' },
  { term: 'Replay', definition: 'Re-running a settlement from its stored input and configuration snapshot. The same result hash proves the calculation.' },
  { term: 'Rate units', definition: 'Percentages stored as whole numbers: percent × 1,000,000. 2.9% is 2,900,000.' },
  { term: 'Half-even rounding', definition: 'Rounds a half to the nearest even digit (0.125 → 0.12, 0.135 → 0.14) so rounding does not drift in one direction.' },
  { term: 'Minor units', definition: 'The smallest unit of a currency: cents (USD, 2 decimals), yen (JPY, 0) and fils (KWD, 3).' },
  { term: 'Idempotency key', definition: 'A unique key sent with a trade, refund or export. Repeating the request with the same key returns the original result instead of posting twice.' },
];
