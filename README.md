# Gate Wan

Phase 1 foundation for Gate Wan («شبکه خدمات دیجیتال»).

- App: Flutter (Dart) + Rust via `flutter_rust_bridge` 2.13.0.
- App ID: `com.gatewan.gatewan`.
- Targets: Android 8.0+ (API 26), Windows 10+, Linux, macOS, iOS.
- Local database: SQLite encrypted with SQLCipher. The 256-bit key is stored
  with `flutter_secure_storage` (Android Keystore / Apple Keychain / platform
  secure store), never in source or logs.
- Texts: reviewed Persian and English ARB files under `lib/core/i18n`.

## Structure

- `lib/core`: `i18n`, `security`, `network`, `device`, `data`.
- `lib/features`: `startup`, `auth`, `registration`, `face`, `map`,
  `recovery`, `report`, `org`, `admin`.
- `rust/src`: `api`, `crypto`, `face`, `nostr`, `shamir`.
- `rust_builder`: Cargokit plugin that builds and bundles the Rust crate.
- `Gate Wan`: logo and job dataset from the owner.

## Checks

```bash
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
cargo test --manifest-path rust/Cargo.toml
```

Regenerate Dart bindings after changing the Rust API:

```bash
flutter_rust_bridge_codegen generate
```
