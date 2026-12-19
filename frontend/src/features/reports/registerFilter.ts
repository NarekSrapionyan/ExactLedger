/** The register's filters; an empty currency or date means all currencies or no bound. */
export interface RegisterFilter {
  currency: string;
  from: string;
  to: string;
}

export function isValidPeriod({ from, to }: RegisterFilter): boolean {
  return !(from && to && from > to);
}
