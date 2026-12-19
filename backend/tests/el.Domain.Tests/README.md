# Domain tests

Unit and property tests for exact money, rounding, allocation, double-entry journals, settlements, escrow and refunds. The test project references `el.Domain` only and does not require a database or Docker.

Run from `backend/`:

```sh
dotnet test tests/el.Domain.Tests -c Release
```

Use the SDK pinned in `backend/global.json`. See the [Backend guide](../../README.md#develop-and-test) for the full test suite.
