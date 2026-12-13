using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;

namespace el.Infrastructure.Persistence.Migrations;

/// <summary>Allow frozen account-register CSVs without changing existing artifacts.</summary>
[DbContext(typeof(ExactLedgerDbContext))]
[Migration("20261213000000_AccountRegisterExports")]
public sealed class AccountRegisterExports : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder) => migrationBuilder.Sql("""
        ALTER TABLE ledger.report_exports DROP CONSTRAINT report_exports_kind_check;
        ALTER TABLE ledger.report_exports ADD CONSTRAINT report_exports_kind_check
            CHECK (kind IN ('journal-register', 'payee-statement', 'account-balances', 'trial-balance',
                'payout-instructions', 'batch-summary', 'account-register'));
        """);

    protected override void Down(MigrationBuilder migrationBuilder) => migrationBuilder.Sql("""
        ALTER TABLE ledger.report_exports DROP CONSTRAINT report_exports_kind_check;
        ALTER TABLE ledger.report_exports ADD CONSTRAINT report_exports_kind_check
            CHECK (kind IN ('journal-register', 'payee-statement', 'account-balances', 'trial-balance',
                'payout-instructions', 'batch-summary'));
        """);
}
