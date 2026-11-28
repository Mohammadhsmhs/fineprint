# FinePrint Agent Rules

- **Stack**: 100% pure native iOS — Swift 6, SwiftUI, UIKit Share Extension bridge, Vision, EventKit, FoundationModels, PhotosUI, XcodeGen (`project.yml`), zero external packages.
- **Skills**:
  - Activate `.agents/skills/swift-clean-architecture/SKILL.md` when adding or refactoring features.
  - Activate `.agents/skills/gof-design-patterns/SKILL.md` when designing abstractions, services, or analyzers.
  - Activate `.agents/skills/ios-quality-review/SKILL.md` before finishing a feature or pushing to GitHub.
- **Hard Constraints**:
  - Never use `UIApplication.shared` or `openURL` in `Sources/Shared/` or `Sources/ShareExtension/`.
  - Never decode full-resolution `UIImage` in the Share Extension; always downsample via `CGImageSourceCreateThumbnailAtIndex` (`maxPixelSize: 1600`).
  - Never import `SwiftUI`, `UIKit`, `Vision`, `EventKit`, or `FoundationModels` inside `Sources/Shared/Domain/`.
  - Never use `SwiftData`; persist atomically via `SharedVaultStore` JSON in App Group `group.com.fineprint.shared`.
  - Never commit `Config/Secrets.plist` or hardcode API keys in Swift source.
- **Efficiency**: Keep files `<200` lines, batch parallel reads/writes, update `project.yml` + run `xcodegen generate` when adding files/targets, and run `xcodebuild` once per completed feature.
