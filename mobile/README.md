# ExactLedger Mobile

The native SwiftUI iOS client for ExactLedger. It supports sign-in, settlements and calculation traces, escrow, balances and statements, clearing, CSV exports and financial configuration. Available screens and actions depend on the account's roles.

**Stack:** Swift, SwiftUI, Alamofire and Keychain. Financial calculations stay on the backend; the app displays exact server results.

## Requirements

- macOS with Xcode 27.2 or later; the project uses the `project.xcproj` format.
- An iOS 18.6 or later simulator or device.
- A running ExactLedger API reachable over HTTPS with a trusted certificate.

Windows can run the backend and Web application. Building and running the iOS app requires a Mac.

## Run in Xcode

1. Prepare and seed the backend using the [Backend guide](../backend/README.md). For local iOS development, follow [Database in Docker, API on the host](../backend/docs/development/local-docker.md#database-in-docker-api-on-the-host) to use its HTTPS endpoint.
2. Open `mobile/ExactLedger/ExactLedger.xcodeproj` in Xcode and let package dependencies resolve.
3. Select the **ExactLedger** target and set `EXACTLEDGER_API_BASE_URL` in **Build Settings** to your API origin. The default is `https://localhost:7243`.
4. Select the **ExactLedger** scheme and an iPhone simulator, then press **Run** (`Command+R`).
5. Sign in with a [seeded account](../backend/README.md#demo-accounts), such as `demo-admin`, and your backend's `SEED_PASSWORD`.

Press **Stop** in Xcode to stop the app. Stop the backend separately when finished.

### Simulator and device addresses

| Environment | API address |
| --- | --- |
| Simulator with API on the same Mac | `https://localhost:7243` |
| Simulator with API on another computer | A reachable HTTPS address for that computer |
| Physical iPhone | A reachable HTTPS hostname with a certificate trusted by the phone |

For the simulator, `localhost` refers to its Mac. On a physical iPhone, it refers to the phone. The default Docker endpoint `http://localhost:8080` cannot be used directly: the app requires HTTPS. See the [networking details](docs/implementation.md#run).

For a physical device, configure your signing team and bundle identifier in Xcode.

## Accounts and sessions

Use the same accounts as Web and Swagger. The backend enforces permissions. The app stores the access token in Keychain and does not save passwords. Expired sessions return to sign-in; there is no public registration or refresh-token flow.

## Tests and build

On a Mac with the required Xcode selected, run from the repository root:

```sh
swift test --package-path mobile
xcodebuild -project mobile/ExactLedger/ExactLedger.xcodeproj \
  -scheme ExactLedger -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

Use `-configuration Release` for a Release build. The Swift package is a test harness for shared application code; Xcode builds the iOS app. CI runs tests and both build configurations.

Before release, manually check role-based workflows, sign-in/out, CSV sharing, error handling, VoiceOver and light/dark layouts with a running backend.

## Project structure

Code lives in `ExactLedger/ExactLedger/`:

| Directory | Responsibility |
| --- | --- |
| `App` | Dependency composition |
| `Models` | API data and validation |
| `Services` | Networking and Keychain |
| `Repositories` | Feature requests and response validation |
| `ViewModels` | Screen state and actions |
| `Views` | SwiftUI screens and components |
| `Resources` | English string catalog |

Tests live in `Tests/AuthTests/`. See the [implementation guide](docs/implementation.md) for API contracts, session handling, exact money display, localization and the optional Holiday Edition.

## Troubleshooting

- **Unable to start:** check `EXACTLEDGER_API_BASE_URL`; it must be a valid HTTPS URL.
- **Connection or certificate error:** check network reachability and certificate trust on the simulator/device. TLS validation is enforced.
- **Login fails:** verify the backend seed completed and use its configured `SEED_PASSWORD`.
- **Feature is missing:** check the account's role and client/participant binding.
