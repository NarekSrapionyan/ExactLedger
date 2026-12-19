import { http } from './http';

/**
 * Text/CSV endpoints. OpenAPI documents them without a response schema, so they are called
 * directly with a text response type instead of through the generated JSON client.
 */

async function getText(url: string): Promise<string> {
  const response = await http.get<string>(url, { responseType: 'text', headers: { Accept: 'text/csv' } });
  return response.data;
}

/** The exported payout instruction CSV of a clearing batch (byte-identical on every download). */
export function downloadClearingExport(batchId: string): Promise<string> {
  return getText(`/v1/clearing-batches/${batchId}/export`);
}

/** A synthetic bank statement for an exported batch. Nothing is paid until it is confirmed. */
export async function simulateStatement(batchId: string): Promise<string> {
  const response = await http.post<string>(`/v1/clearing-batches/${batchId}/simulate-statement`, undefined, {
    responseType: 'text',
    headers: { Accept: 'text/csv' },
  });
  return response.data;
}

/** The stored CSV of an immutable report export. */
export function downloadReportExport(exportId: string): Promise<string> {
  return getText(`/v1/reports/exports/${exportId}/download`);
}
