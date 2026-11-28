# FinePrint

**FinePrint** is a 100% pure-Apple native iOS app and Share Extension that exposes hidden subscription traps, sneaky weekly billing, short free trials, and non-refundable clauses in one tap—before you get charged.

- **Zero third-party dependencies**: Built exclusively with Swift 6, SwiftUI, UIKit Share Extension bridge, Vision, EventKit, PhotosUI, and Apple Intelligence (`FoundationModels` on iOS 26+).
- **Always works, even offline**: Uses a Chain-of-Responsibility analyzer (`AppleIntelligenceAnalyzer` → optional `GeminiFlashAnalyzer` → deterministic offline `HeuristicTrapAnalyzer`).

## 1-Minute Demo Flow
1. **Share from anywhere**: Screenshot a paywall or select subscription terms in Safari/Mail → tap **Share → FinePrint**.
2. **Instant Trap Card**: FinePrint downsamples the image under the Share Extension's 120 MB RAM ceiling, extracts text via `Vision`, calculates the true annualized cost (e.g. `£7.99/week` → `£415.48 / year`), and reveals a colour-coded **Trap Card** with 1–3 concrete red flags.
3. **Act in one tap**: Tap **Set Cancel Reminder (Xd)** to schedule an `EventKit` reminder 2 days before the charge, or **Copy Shareable Trap Card** to export a crisp 3x PNG card.
4. **Check your Vault**: Open the **FinePrint** app to see your cumulative **Traps Caught (£/yr)** hero total, scan photos from your library, test clipboard text, or explore sample traps.

## Architecture & Design Patterns
FinePrint follows **Feature-First Clean Architecture** with strict **SOLID** and **DRY** boundaries:
- **Domain (`Sources/Shared/Domain/`)**: Pure Swift `Sendable` models (`FinePrintReport`, `SavedScan`), typed errors (`FinePrintError`), and narrow protocols (`Contracts.swift`) with zero UI/Apple SDK imports.
- **Data (`Sources/Shared/Data/`)**:
  - **Chain of Responsibility + Strategy**: `ResilientTrapAnalyzer` cascades `AppleIntelligenceAnalyzer` → `GeminiFlashAnalyzer` → `HeuristicTrapAnalyzer`.
  - **Adapters**: `VisionImageExtractor` (ImageIO thumbnail downsampling + `VNRecognizeTextRequest`), `EventKitReminderService`, and `SharedVaultStore` (atomic JSON in App Group `group.com.fineprint.shared`).
  - **Factory**: `.toDomain()` mappers from `@Generable` and JSON DTOs.
- **Presentation (`Sources/Shared/Presentation/`, `Sources/ShareExtension/`, `Sources/App/`)**: Shared `Theme`, `ScanningIndicatorView`, `TrapCardView`, `TrapCardRenderer` (`3x` PNG), and `@Observable @MainActor` `VaultViewModel`.

## Setup
```bash
cp Config/Secrets.example.plist Config/Secrets.plist
xcodegen generate
open FinePrint.xcodeproj
```
Select your **Development Team** under **Signing & Capabilities** for both `FinePrint` and `FinePrintShare` (keeping App Group `group.com.fineprint.shared`), then build and run.
