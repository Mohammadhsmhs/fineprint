---
name: ios-quality-review
description: Audits Clean Architecture boundaries, SOLID/DRY compliance, UI/UX polish, Share Extension API/memory safety, secrets hygiene, and xcodebuild test status before finishing a feature or pushing to GitHub.
---

# iOS Quality Review Checklist

Run this audit after completing a feature or before pushing:

1. **Dependency & Share Extension Safety**:
   - Confirm zero `SwiftUI`, `UIKit`, `Vision`, `EventKit`, or `FoundationModels` imports in `Sources/Shared/Domain/`.
   - Confirm zero `UIApplication.shared` or `openURL` calls in `Sources/Shared/` or `Sources/ShareExtension/`.
   - Confirm Share Extension image handling downsamples via `CGImageSourceCreateThumbnailAtIndex` (`maxPixelSize: 1600`) without decoding a full-resolution `UIImage`.
   - Confirm zero `SwiftData` usage; verify atomic JSON persistence in `SharedVaultStore`.
2. **SOLID & DRY Audit**:
   - Confirm no duplicated colors, spacing, or card layouts across targets.
   - Confirm no business logic in SwiftUI `body` and every Swift file is `<200` lines.
3. **UI/UX Polish**:
   - Verify `.spring(response: 0.42, dampingFraction: 0.82)` reveals, haptic feedback, `.contentTransition(.numericText())` totals, clean 3x `TrapCardRenderer` framing, and zero clipped headlines/flags on compact screens.
4. **Security & GitHub Hygiene**:
   - Confirm `Config/Secrets.plist` is listed in `.gitignore` and zero API keys are hardcoded in Swift files.
   - Confirm `README.md` setup instructions match `project.yml` and `Config/Secrets.example.plist`.
5. **Build & Test Verification**:
   - Run `xcodegen generate` and `xcodebuild -project FinePrint.xcodeproj -scheme FinePrint -destination 'platform=iOS Simulator,id=<UDID>' CODE_SIGNING_ALLOWED=NO build test` and verify 0 errors.
