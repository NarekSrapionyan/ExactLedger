using System.Globalization;
using System.Net;
using System.Net.Http.Json;
using System.Security.Cryptography;
using System.Text;
using el.Api.Clearing;
using el.Api.Escrow;
using el.Api.Ledger;
using el.Api.Reporting;
using el.Api.Settlements;
using el.Application.Queries;
using el.Application.Reporting;
using el.Infrastructure.Persistence;
using el.IntegrationTests.Persistence;
using static el.IntegrationTests.EscrowApiTests;

namespace el.IntegrationTests;

[Collection(PostgreSqlCollection.Name)]
[Trait("Category", PostgreSqlCollection.Category)]
public sealed class ClientReadApiTests(PostgreSqlFixture database)
{
    [Fact]
    public async Task Name_lookups_respect_party_visibility_and_do_not_expose_identity_secrets()
    {
        await using var host = await IdentityApiHost.CreateAsync(database);
        var profile = await PublishProfileAsync(host, escrow: true);
        await SubmitAsync(host, profile, "MKT-NAMES", Today.AddDays(-10));
        var own = SyntheticSeed.SellerOne.Id.Value;
        var other = SyntheticSeed.SellerTwo.Id.Value;
        var path = $"/v1/parties/names?ids={own},{other},{Guid.NewGuid()}";
        foreach (var user in new[] { "finance", "admin", "auditor" })
        {
            using var response = await host.GetAsAsync(user, path);
            response.EnsureSuccessStatusCode();
            var names = (await response.Content.ReadFromJsonAsync<DisplayName[]>(Json))!;
            Assert.Equal(2, names.Length);
            Assert.All(names, row => Assert.False(string.IsNullOrWhiteSpace(row.Name)));
        }
        foreach (var user in new[] { "payee-seller-1", "integrator" })
        {
            using var response = await host.GetAsAsync(user, path);
            response.EnsureSuccessStatusCode();
            Assert.Equal(own, Assert.Single((await response.Content.ReadFromJsonAsync<DisplayName[]>(Json))!).Id);
        }
        using var isolated = await host.GetAsAsync("integrator-other", path + "&clientId=demo-client-1");
        Assert.Empty((await isolated.Content.ReadFromJsonAsync<DisplayName[]>(Json))!);
        var actor = await host.ScalarAsync<Guid>("SELECT id FROM ledger.identities WHERE username = 'admin'");
        using var namesResponse = await host.GetAsAsync("finance", $"/v1/users/names?ids={actor}");
        var name = Assert.Single((await namesResponse.Content.ReadFromJsonAsync<DisplayName[]>(Json))!);
        Assert.Equal("admin", name.Name);
        var json = await namesResponse.Content.ReadAsStringAsync();
        Assert.DoesNotContain("password", json, StringComparison.OrdinalIgnoreCase);
        Assert.DoesNotContain("roles", json, StringComparison.OrdinalIgnoreCase);
        using var denied = await host.GetAsAsync("payee-seller-1", $"/v1/users/names?ids={actor}");
        Assert.Equal(HttpStatusCode.Forbidden, denied.StatusCode);
        using var invalid = await host.GetAsAsync("finance", "/v1/parties/names?ids=invalid");
        Assert.Equal(HttpStatusCode.BadRequest, invalid.StatusCode);
        using var excessive = await host.GetAsAsync("finance", "/v1/parties/names?ids=" + string.Join(',', Enumerable.Repeat(own, 101)));
        Assert.Equal(HttpStatusCode.BadRequest, excessive.StatusCode);
        using var anonymous = await host.Client.GetAsync(path);
        Assert.Equal(HttpStatusCode.Unauthorized, anonymous.StatusCode);
    }

    [Fact]
    public async Task Escrow_filters_counts_and_release_time_cover_the_scope_beyond_the_page()
    {
        await using var host = await IdentityApiHost.CreateAsync(database);
        var profile = await PublishProfileAsync(host, escrow: true);
        var due = await SubmitAsync(host, profile, "MKT-DUE", Today.AddDays(-10), "read-due");
        var future = await SubmitAsync(host, profile, "MKT-FUTURE", Today.AddDays(-1), "read-future");
        var foreign = future.Input with { TradeId = "MKT-FOREIGN", Beneficiaries = [new("seller", SyntheticSeed.SellerTwo.Id.Value, "Remainder", 0, 0)] };
        using var posted = await SendAsync(host, "integrator", HttpMethod.Post, "/v1/settlements", foreign, "foreign-read");
        posted.EnsureSuccessStatusCode();
        using var first = await host.GetAsAsync("finance", "/v1/escrow?state=held&limit=1");
        Assert.Equal("3", Assert.Single(first.Headers.GetValues("X-Total-Count")));
        Assert.Single((await first.Content.ReadFromJsonAsync<EscrowHoldResponse[]>(Json))!);
        using var beyond = await host.GetAsAsync("finance", "/v1/escrow?offset=1000&state=held");
        Assert.Equal("3", Assert.Single(beyond.Headers.GetValues("X-Total-Count")));
        Assert.Empty((await beyond.Content.ReadFromJsonAsync<EscrowHoldResponse[]>(Json))!);
        using var countsResponse = await host.GetAsAsync("payee-seller-1", "/v1/escrow/counts");
        Assert.Equal(new EscrowCounts(2, 2, 1, 0, 0), await countsResponse.Content.ReadFromJsonAsync<EscrowCounts>(Json));
        using var dueResponse = await host.GetAsAsync("payee-seller-1", "/v1/escrow?state=DUE");
        var hold = Assert.Single((await dueResponse.Content.ReadFromJsonAsync<EscrowHoldResponse[]>(Json))!);
        Assert.Equal("MKT-DUE", hold.TradeId);
        Assert.Null(hold.ReleasedAtUtc);
        var release = await ReleaseAsync(host, hold.Id);
        using var releasedResponse = await host.GetAsAsync("payee-seller-1", "/v1/escrow?state=released");
        var released = Assert.Single((await releasedResponse.Content.ReadFromJsonAsync<EscrowHoldResponse[]>(Json))!);
        Assert.Equal(release.ReleasedAtUtc, released.ReleasedAtUtc);
        Assert.Equal(due.Id, released.SettlementId);
        using var refund = await SendAsync(host, "integrator", HttpMethod.Post, $"/v1/settlements/{future.Id}/refund",
            new RefundRequest(future.Input.Gross, "Synthetic read-contract test"), "read-refund");
        refund.EnsureSuccessStatusCode();
        using var after = await host.GetAsAsync("payee-seller-1", "/v1/escrow/counts");
        Assert.Equal(new EscrowCounts(2, 0, 0, 1, 1), await after.Content.ReadFromJsonAsync<EscrowCounts>(Json));
        using var refundedResponse = await host.GetAsAsync("payee-seller-1", "/v1/escrow?state=refunded");
        var refunded = Assert.Single((await refundedResponse.Content.ReadFromJsonAsync<EscrowHoldResponse[]>(Json))!);
        Assert.Equal(future.Id, refunded.SettlementId);
        Assert.Null(refunded.ReleasedAtUtc);
        using var invalid = await host.GetAsAsync("finance", "/v1/escrow?state=unknown");
        Assert.Equal(HttpStatusCode.BadRequest, invalid.StatusCode);
    }

    [Fact]
    public async Task Paged_totals_preserve_ownership_and_array_contracts()
    {
        await using var host = await IdentityApiHost.CreateAsync(database);
        var profile = await PublishProfileAsync(host, escrow: false);
        await SubmitAsync(host, profile, "MKT-COUNT-1", Today, "read-count-1");
        await SubmitAsync(host, profile, "MKT-COUNT-2", Today, "read-count-2");
        using var settlements = await host.GetAsAsync("finance", "/v1/settlements?limit=1");
        var page = (await settlements.Content.ReadFromJsonAsync<SettlementPageResponse>(Json))!;
        Assert.Single(page.Items);
        Assert.Equal(2, page.TotalCount);
        using var isolated = await host.GetAsAsync("integrator-other", "/v1/settlements");
        Assert.Equal(0, (await isolated.Content.ReadFromJsonAsync<SettlementPageResponse>(Json))!.TotalCount);
        using var parties = await host.GetAsAsync("admin", "/v1/parties?limit=1");
        Assert.Equal((await host.ScalarAsync<long>("SELECT count(*) FROM ledger.parties")).ToString(CultureInfo.InvariantCulture),
            Assert.Single(parties.Headers.GetValues("X-Total-Count")));
        using var prepare = await SendAsync(host, "finance", HttpMethod.Post, "/v1/clearing-batches",
            new PrepareBatchRequest(DateOnly.FromDateTime(Today.DateTime), "USD"));
        prepare.EnsureSuccessStatusCode();
        using var batches = await host.GetAsAsync("finance", "/v1/clearing-batches?limit=1");
        Assert.Equal("1", Assert.Single(batches.Headers.GetValues("X-Total-Count")));
        Assert.Single((await batches.Content.ReadFromJsonAsync<ClearingBatchResponse[]>(Json))!);
    }

    [Fact]
    public async Task Account_register_export_matches_period_read_and_retries_preserve_original_bytes()
    {
        await using var host = await IdentityApiHost.CreateAsync(database);
        var profile = await PublishProfileAsync(host, escrow: false);
        await SubmitAsync(host, profile, "MKT-REGISTER", Today);
        var date = DateOnly.FromDateTime(Today.DateTime);
        var filter = new ReportFilter(Currency: "USD", From: date, To: date);
        var path = $"/v1/reports/account-register?currency=USD&from={date:yyyy-MM-dd}&to={date:yyyy-MM-dd}";
        using var reportResponse = await host.GetAsAsync("finance", path);
        reportResponse.EnsureSuccessStatusCode();
        var report = (await reportResponse.Content.ReadFromJsonAsync<ReportResponse>(Json))!;
        using var registerResponse = await host.GetAsAsync("finance", $"/v1/ledger/accounts?currency=USD&from={date:yyyy-MM-dd}&to={date:yyyy-MM-dd}");
        foreach (var row in (await registerResponse.Content.ReadFromJsonAsync<AccountRegisterResponse[]>(Json))!)
        {
            var actual = Assert.Single(report.Rows, item => item["accountId"] == row.Id.ToString("D"));
            Assert.Equal(row.OpeningBalance.Amount, actual["openingBalance"]);
            Assert.Equal(row.ClosingBalance.Amount, actual["closingBalance"]);
            Assert.Equal(row.DebitTotal.Amount, actual["debit"]);
            Assert.Equal(row.CreditTotal.Amount, actual["credit"]);
        }
        using var exported = await SendAsync(host, "finance", HttpMethod.Post, "/v1/reports/account-register/exports", filter, "register-export");
        exported.EnsureSuccessStatusCode();
        var artifact = (await exported.Content.ReadFromJsonAsync<ReportExportResponse>(Json))!;
        Assert.Equal(report.RecordCount, artifact.RecordCount);
        using var bytesResponse = await host.GetAsAsync("finance", artifact.DownloadUrl);
        bytesResponse.EnsureSuccessStatusCode();
        var bytes = await bytesResponse.Content.ReadAsByteArrayAsync();
        Assert.Equal(artifact.Sha256, Convert.ToHexStringLower(SHA256.HashData(bytes)));
        Assert.StartsWith(string.Join(',', report.Columns), Encoding.UTF8.GetString(bytes));
        using var retry = await SendAsync(host, "finance", HttpMethod.Post, "/v1/reports/account-register/exports", filter, "register-export");
        Assert.Equal(await exported.Content.ReadAsStringAsync(), await retry.Content.ReadAsStringAsync());
        using var changed = await SendAsync(host, "finance", HttpMethod.Post, "/v1/reports/account-register/exports", filter with { Currency = "JPY" }, "register-export");
        Assert.Equal(HttpStatusCode.Conflict, changed.StatusCode);
        using var denied = await host.GetAsAsync("payee-seller-1", path);
        Assert.Equal(HttpStatusCode.Forbidden, denied.StatusCode);
        using var ignoredFilter = await host.GetAsAsync("finance", path + "&batchId=" + Guid.NewGuid());
        Assert.Equal(HttpStatusCode.BadRequest, ignoredFilter.StatusCode);
    }
}
