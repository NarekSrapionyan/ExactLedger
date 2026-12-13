import { z } from 'zod';
import type { ProfileRequest } from '@/api/generated/model';
import { percentToRateUnits, rateUnitsToPercent } from '@/lib/format';
import { CURRENCIES, exampleAmount, isCurrency } from '@/lib/money';
import { newGuid } from '@/lib/ids';
import { checkAmounts, codeSchema, guidSchema, noteSchema, percentSchema, toUtcIso, toUtcLocal, utcInstantSchema } from '../validation';

const fixtureSchema = z.object({
  note: noteSchema(2000, 'Describe the example.'),
  gross: z.string(),
  share: z.string(),
  expectedCommission: z.string(),
  expectedProcessor: z.string(),
  expectedEscrow: z.string(),
  expectedPayable: z.string(),
});

/** Mirrors CorporateFeeProfile.Validate and KnowledgeService (knowledge-configuration.md). */
export const profileSchema = z
  .object({
    profileId: guidSchema,
    version: z.string().regex(/^[1-9]\d{0,8}$/, 'Versions start at 1.'),
    clientId: z.string().trim().min(1, 'Enter the client ID.').max(100, 'Client IDs are at most 100 characters.'),
    corporateCode: codeSchema,
    currency: z.enum(CURRENCIES, 'Choose USD, JPY or KWD.'),
    commissionPercent: percentSchema,
    processorPercent: percentSchema,
    processorFixed: z.string(),
    processorFloor: z.string(),
    processorCap: z.string(),
    roundingMode: z.enum(['HalfEven', 'HalfAwayFromZero', 'TowardZero']),
    escrowPercent: percentSchema,
    holdDays: z.string().regex(/^(?:[0-9]|[12][0-9]|30)$/, 'Hold days are 0 to 30; 0 means no escrow.'),
    commissionAccountId: guidSchema,
    processorAccountId: guidSchema,
    effectiveFrom: utcInstantSchema,
    effectiveTo: utcInstantSchema,
    sourceNote: noteSchema(2000, 'Explain the source or assumption of these values.'),
    isSynthetic: z.boolean(),
    fixtures: z.array(fixtureSchema).min(1, 'Attach at least one worked example.').max(100, 'Attach at most 100 examples.'),
  })
  .superRefine((value, context) => {
    checkAmounts(context, value.currency, [
      { path: ['processorFixed'], value: value.processorFixed },
      { path: ['processorFloor'], value: value.processorFloor, optional: true },
      { path: ['processorCap'], value: value.processorCap, optional: true },
    ]);
    value.fixtures.forEach((fixture, index) => {
      checkAmounts(context, value.currency, [
        { path: ['fixtures', index, 'gross'], value: fixture.gross, allowZero: false },
        { path: ['fixtures', index, 'share'], value: fixture.share },
        { path: ['fixtures', index, 'expectedCommission'], value: fixture.expectedCommission },
        { path: ['fixtures', index, 'expectedProcessor'], value: fixture.expectedProcessor },
        { path: ['fixtures', index, 'expectedEscrow'], value: fixture.expectedEscrow },
        { path: ['fixtures', index, 'expectedPayable'], value: fixture.expectedPayable },
      ]);
    });
    if (value.effectiveFrom >= value.effectiveTo) {
      context.addIssue({ code: 'custom', path: ['effectiveTo'], message: 'The end must be after the start.' });
    }
  });

export type ProfileForm = z.infer<typeof profileSchema>;
export type ProfileFixtureForm = ProfileForm['fixtures'][number];

export function emptyFixture(currency: string): ProfileFixtureForm {
  const amount = isCurrency(currency) ? exampleAmount(currency) : '';
  return { note: '', gross: amount, share: amount, expectedCommission: '', expectedProcessor: '', expectedEscrow: '', expectedPayable: '' };
}

export function newProfileForm(): ProfileForm {
  return {
    profileId: newGuid(), version: '1', clientId: '', corporateCode: '', currency: 'USD',
    commissionPercent: '0', processorPercent: '0', processorFixed: '0.00', processorFloor: '', processorCap: '',
    roundingMode: 'HalfEven', escrowPercent: '0', holdDays: '0', commissionAccountId: '', processorAccountId: '',
    effectiveFrom: '', effectiveTo: '', sourceNote: '', isSynthetic: true, fixtures: [emptyFixture('USD')],
  };
}

/** Form values from saved content. A new version copies the content with version + 1 starting where it ended. */
export function profileFormFrom(content: ProfileRequest, asNewVersion: boolean): ProfileForm {
  return {
    profileId: content.profileId,
    version: asNewVersion ? String(Number(content.version) + 1) : String(content.version),
    clientId: content.clientId,
    corporateCode: content.corporateCode,
    currency: isCurrency(content.currency) ? content.currency : 'USD',
    commissionPercent: rateUnitsToPercent(content.commissionRateUnits),
    processorPercent: rateUnitsToPercent(content.processorRateUnits),
    processorFixed: content.processorFixed.amount,
    processorFloor: content.processorFloor?.amount ?? '',
    processorCap: content.processorCap?.amount ?? '',
    roundingMode: content.roundingMode as ProfileForm['roundingMode'],
    escrowPercent: rateUnitsToPercent(content.escrowRateUnits),
    holdDays: String(content.holdDays),
    commissionAccountId: content.commissionAccountId,
    processorAccountId: content.processorAccountId,
    effectiveFrom: toUtcLocal(asNewVersion ? content.effectiveTo : content.effectiveFrom),
    effectiveTo: asNewVersion ? '' : toUtcLocal(content.effectiveTo),
    sourceNote: content.sourceNote,
    isSynthetic: content.isSynthetic,
    fixtures: content.fixtures.map((fixture) => ({
      note: fixture.note,
      gross: fixture.gross.amount,
      share: fixture.share.amount,
      expectedCommission: fixture.expectedCommission.amount,
      expectedProcessor: fixture.expectedProcessor.amount,
      expectedEscrow: fixture.expectedEscrow.amount,
      expectedPayable: fixture.expectedPayable.amount,
    })),
  };
}

/** The API request; every amount stays a decimal string with the profile's currency. */
export function toProfileRequest(form: ProfileForm): ProfileRequest {
  const money = (amount: string) => ({ amount: amount.trim(), currency: form.currency });
  return {
    profileId: form.profileId,
    version: Number(form.version),
    clientId: form.clientId.trim(),
    corporateCode: form.corporateCode.trim(),
    currency: form.currency,
    commissionRateUnits: percentToRateUnits(form.commissionPercent) ?? 0,
    processorRateUnits: percentToRateUnits(form.processorPercent) ?? 0,
    processorFixed: money(form.processorFixed),
    processorFloor: form.processorFloor.trim() ? money(form.processorFloor) : null,
    processorCap: form.processorCap.trim() ? money(form.processorCap) : null,
    roundingMode: form.roundingMode,
    escrowRateUnits: percentToRateUnits(form.escrowPercent) ?? 0,
    holdDays: Number(form.holdDays),
    commissionAccountId: form.commissionAccountId,
    processorAccountId: form.processorAccountId,
    effectiveFrom: toUtcIso(form.effectiveFrom),
    effectiveTo: toUtcIso(form.effectiveTo),
    sourceNote: form.sourceNote.trim(),
    isSynthetic: form.isSynthetic,
    fixtures: form.fixtures.map((fixture) => ({
      note: fixture.note.trim(),
      gross: money(fixture.gross),
      share: money(fixture.share),
      expectedCommission: money(fixture.expectedCommission),
      expectedProcessor: money(fixture.expectedProcessor),
      expectedEscrow: money(fixture.expectedEscrow),
      expectedPayable: money(fixture.expectedPayable),
    })),
  };
}
