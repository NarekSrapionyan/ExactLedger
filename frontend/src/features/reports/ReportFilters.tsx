import { Field, Input, Select } from '@/components/ui/Field';
import { GUID_PATTERN } from '@/lib/ids';
import { CURRENCIES } from '@/lib/money';
import type { ReportKind } from '@/lib/roles';
import { REPORT_KINDS } from './reportKinds';
import { usePartyOptions } from './usePartyOptions';

export interface FilterState {
  currency: string;
  from: string;
  to: string;
  batchId: string;
  partyId: string;
}

interface ReportFiltersProps {
  kind: ReportKind;
  payee: boolean;
  value: FilterState;
  onChange: (value: FilterState) => void;
}

/** The filters each report kind accepts (currency, UTC period, batch, payee). */
export function ReportFilters({ kind, payee, value, onChange }: ReportFiltersProps) {
  const info = REPORT_KINDS[kind];
  const set = (patch: Partial<FilterState>) => onChange({ ...value, ...patch });
  const showParty = !payee && info.party !== 'none';
  const partyOptions = usePartyOptions(showParty, value.currency);

  return (
    <div className="mb-5 grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
      <Field label="Currency">
        {({ id }) => (
          <Select id={id} value={value.currency} onChange={(event) => set({ currency: event.target.value })}>
            {CURRENCIES.map((currency) => <option key={currency} value={currency}>{currency} only</option>)}
            <option value="">All currencies (separate totals)</option>
          </Select>
        )}
      </Field>
      {info.period && (
        <>
          <Field label="From (UTC)">
            {({ id }) => <Input id={id} type="date" value={value.from} max={value.to || undefined} onChange={(event) => set({ from: event.target.value })} />}
          </Field>
          <Field label="To (UTC, inclusive)">
            {({ id }) => <Input id={id} type="date" value={value.to} min={value.from || undefined} onChange={(event) => set({ to: event.target.value })} />}
          </Field>
        </>
      )}
      {info.batch && (
        <Field label="Batch" error={value.batchId && !GUID_PATTERN.test(value.batchId) ? 'Enter a batch ID (GUID).' : undefined}>
          {({ id, describedBy, invalid }) => (
            <Input id={id} aria-describedby={describedBy} invalid={invalid} placeholder="All batches" value={value.batchId} onChange={(event) => set({ batchId: event.target.value.trim() })} />
          )}
        </Field>
      )}
      {showParty && (
        <Field
          label={info.party === 'required' ? 'Payee party ID (required)' : 'Party ID'}
          error={value.partyId && !GUID_PATTERN.test(value.partyId) ? 'Enter a party ID (GUID).' : undefined}
        >
          {({ id, describedBy, invalid }) => (
            <>
              <Input
                id={id}
                list={`${id}-options`}
                aria-describedby={describedBy}
                invalid={invalid}
                placeholder={info.party === 'required' ? 'Choose or paste a party ID' : 'All parties'}
                value={value.partyId}
                onChange={(event) => set({ partyId: event.target.value.trim() })}
                className="font-mono text-mono-md"
                autoComplete="off"
              />
              <datalist id={`${id}-options`}>
                {partyOptions.map((option) => <option key={option.id} value={option.id} label={option.label} />)}
              </datalist>
            </>
          )}
        </Field>
      )}
    </div>
  );
}
