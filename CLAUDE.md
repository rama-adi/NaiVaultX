# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

NaiVault is a macOS desktop application for securely storing and organizing NovelAI-generated images. It's a hybrid **Swift 6 / Rust** project: SwiftUI handles the UI, while a Rust static library (`libnaivault_store_core.a`) manages the encrypted SQLite database backend.

Vault files use the `.naivl` extension and store all image data, thumbnails, captions, and categories in a single encrypted SQLite database.

## Build & Run

**Prerequisites:** Xcode 26+, Rust toolchain (cargo)

- **Build the full app:** Open `NaiVault.xcodeproj` in Xcode and build (Cmd+B). An Xcode build phase shell script runs `cargo build --release` automatically for the Rust library.
- **Build Rust library only:** `cd naivault_store_core && cargo build --release` (output: `.cargo-target/release/libnaivault_store_core.a`)
- **Run Rust tests:** `cd naivault_store_core && cargo test`

There are no Swift test targets configured yet. Swift previews use mock backends (`VaultClient.mock(state:)`).

## Post-Task Verification

After every task, build the project and fix any issues before considering the task complete:

```
xcodebuild -project NaiVault.xcodeproj -scheme NaiVault -destination 'platform=macOS' build 2>&1 | xcsift -f toon -w
```

## Architecture

### Data Flow

```
SwiftUI Views → VaultClient (DI) → NaiVaultActor (async wrapper) → Rust FFI → SQLite
```

- **`VaultClient`** (`Dependencies/VaultClient.swift`): Point-Free Dependencies protocol with `liveValue`, `previewValue`, and `testValue`. Entry point for all vault operations. Provides `create` and `unlock` which return a `VaultSession` struct of closures.
- **`NaiVaultActor`** (`NaiVaultActor.swift`): Swift actor wrapping the C FFI calls to Rust. Owns the opaque `VaultHandle` pointer.
- **Rust FFI** (`naivault_store_core/src/ffi.rs`): `extern "C"` functions exposed via C header (`include/naivault_store_core.h`) and module map (`include/module.modulemap`), imported as `NaiVaultStoreCore` module.

### Swift UI Layer

- **`VaultStore`** (`Views/Splash/VaultStore.swift`): Main `@Observable` state container for the app. Injected via `.environment()`. Manages vault session lifecycle and current UI state.
- **ViewModels**: `HomeViewModel`, `BulkIngestViewModel` — per-feature `@Observable` classes.
- **AppKit interop**: `Views/AppKitUI/` contains `NSViewRepresentable` wrappers for `NSCollectionView` (thumbnail grid) and custom `NSView` (gallery view) for performance.

### Rust Storage Layer

- **`store.rs`**: Core `VaultStore` struct — open/create/unlock, insert/delete images, category/caption management, pagination.
- **`crypto.rs`**: AES-256-GCM encryption with Argon2id key derivation. Envelope encryption: random VaultKey encrypted by password-derived KEK.
- **`schema.rs`**: SQLite schema with migration support. Tables: `vault_metadata`, `images`, `captions`, `image_captions`, `categories`, `category_images`.
- **`metadata.rs`**: NovelAI PNG metadata parsing (extracts prompt tokens as captions).

### Navigation Structure

`NaiVaultApp` defines two window groups (`main` at 800x600, `welcome` at 640x680). The main window routes between `SplashView` (locked) and `HomeView` (unlocked). `HomeView` uses `NavigationSplitView` with a sidebar for: All Items, Bulk Ingest, All Tags, Manage Categories, per-category views, and Vault Settings.

## Key Conventions

- **Dependency injection**: All vault operations go through `@Dependency(\.vaultClient)`, never direct `NaiVaultActor` instantiation in views.
- **State**: Use `@Observable` macro (Observation framework), not `ObservableObject`/`@Published`.
- **Concurrency**: Swift actors + async/await. `NaiVaultActor` isolates all FFI calls.
- **Error propagation across FFI**: Rust writes error strings to a `*mut *mut c_char` out-parameter; Swift reads and converts to `NaiVaultActorError`.
- **Mock system**: `VaultClient.mock(state:)` with `.locked`, `.unlockedEmpty`, `.unlockedSeeded` states backed by `MockVaultBackend` actor for previews and tests.

## Swift Package Dependencies

- `swift-dependencies` (Point-Free) — dependency injection
- `swiftui-navigation` (Point-Free) — navigation utilities
- `swift-case-paths` (Point-Free) — enum case path handling
