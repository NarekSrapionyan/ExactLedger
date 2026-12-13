import { z } from 'zod';
import type { RuleRequest } from '@/api/generated/model';
import { percentToRateUnits, rateUnitsToPercent } from '@/lib/format';
import { CURRENCIES, exampleAmount, isCurrency } from '@/lib/money';
import { newGuid } from '@/lib/ids';
import { checkAmounts, checkPeriod, codeSchema, EMPTY_PERIOD, guidSchema, noteSchema, percentSchema, periodFieldsFrom, periodRequest, periodSchemaFields } from '../validation';

/** Mirrors DeductionRule.Validate: Gross base only, sequence 1–1000, Payable beneficiary account. */
export const ruleSchema = z
  .object({
    ruleId: guidSchema,
    version: z.string().regex(/^[1-9]\d{0,8}$/, 'Versions start at 1.'),
    regionCode: codeSchema,
    deductionTypeCode: codeSchema,
    ratePercent: percentSchema,
    sequence: z.string().regex(/^(?:[1-9]\d{0,2}|1000)$/, 'Sequence is 1 to 1000.'),
    beneficiaryAccountId: guidSchema,
    currency: z.enum(CURRENCIES, 'Choose USD, JPY or KWD.'),
    roundingMode: z.enum(['HalfEven', 'HalfAwayFromZero', 'TowardZero']),
    ...periodSchemaFields,
    sourceNote: noteSchema(2000, 'Explain the source or assumption of this rate.'),
    isSynthetic: z.boolean(),
    fixtures: z
      .array(z.object({ note: noteSchema(2000, 'Describe the example.'), gross: z.string(), expectedDeduction: z.string() }))
      .min(1, 'Attach at least one worked example.')
      .max(100, 'Attach at most 100 examples.'),
  })
  .superRefine((value, context) => {
    value.fixtures.forEach((fixture, index) => {
      checkAmounts(context, value.currency, [
        { path: ['fixtures', index, 'gross'], value: fixture.gross, allowZero: false },
        { path: ['fixtures', index, 'expectedDeduction'], value: fixture.expectedDeduction },
      ]);
    });
    checkPeriod(context, value);
  });

export type RuleForm = z.infer<typeof ruleSchema>;

export function emptyRuleFixture(currency: string): RuleForm['fixtures'][number] {
  return { note: '', gross: isCurrency(currency) ? exampleAmount(currency) : '', expectedDeduction: '' };
}

export function newRuleForm(): RuleForm {
  return {
    ruleId: newGuid(), version: '1', regionCode: '', deductionTypeCode: '', ratePercent: '0', sequence: '1',
    beneficiaryAccountId: '', currency: 'USD', roundingMode: 'HalfEven', ...EMPTY_PERIOD,
    sourceNote: '', isSynthetic: true, fixtures: [emptyRuleFixture('USD')],
  };
}

export function ruleFormFrom(content: RuleRequest, asNewVersion: boolean): RuleForm {
  return {
    ruleId: content.ruleId,
    version: asNewVersion ? String(Number(content.version) + 1) : String(content.version),
    regionCode: content.regionCode,
    deductionTypeCode: content.deductionTypeCode,
    ratePercent: rateUnitsToPercent(content.rateUnits),
    sequence: String(content.sequence),
    beneficiaryAccountId: content.beneficiaryAccountId,
    currency: isCurrency(content.currency) ? content.currency : 'USD',
    roundingMode: content.roundingMode as RuleForm['roundingMode'],
    ...periodFieldsFrom(content, asNewVersion),
    sourceNote: content.sourceNote,
    isSynthetic: content.isSynthetic,
    fixtures: content.fixtures.map((fixture) => ({ note: fixture.note, gross: fixture.gross.amount, expectedDeduction: fixture.expectedDeduction.amount })),
  };
}

export function toRuleRequest(form: RuleForm): RuleRequest {
  const money = (amount: string) => ({ amount: amount.trim(), currency: form.currency });
  return {
    ruleId: form.ruleId,
    version: Number(form.version),
    regionCode: form.regionCode.trim(),
    deductionTypeCode: form.deductionTypeCode.trim(),
    calculationBase: 'Gross',
    rateUnits: percentToRateUnits(form.ratePercent) ?? 0,
    sequence: Number(form.sequence),
    beneficiaryAccountId: form.beneficiaryAccountId,
    currency: form.currency,
    roundingMode: form.roundingMode,
    ...periodRequest(form),
    sourceNote: form.sourceNote.trim(),
    isSynthetic: form.isSynthetic,
    fixtures: form.fixtures.map((fixture) => ({ note: fixture.note.trim(), gross: money(fixture.gross), expectedDeduction: money(fixture.expectedDeduction) })),
  };
}
