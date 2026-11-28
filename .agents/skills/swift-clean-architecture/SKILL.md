---
name: swift-clean-architecture
description: Enforces Feature-First Clean Architecture, SOLID principles, DRY shared components, and zero-bloat conventions when creating, structuring, or refactoring Swift and SwiftUI features or modules.
---

# Swift Clean Architecture & SOLID Guide

## 1. Layering & Dependency Rule
Organize code into `Domain/`, `Data/`, and `Presentation/` (shared or per-feature):
- **Domain/**: 100% pure Swift (`Foundation` only). Zero `SwiftUI`, `UIKit`, `Vision`, `EventKit`, or `FoundationModels` imports. Holds `Sendable` value models, typed errors, and narrow protocols.
- **Data/**: Concrete adapters, persistence, OCR, AI/heuristic analyzers, and system framework bridges conforming to Domain protocols.
- **Presentation/**: `@Observable @MainActor` view models and thin declarative SwiftUI views. No business parsing or persistence logic inside `body`.

## 2. SOLID Principles
- **SRP**: Keep every file `<200` lines with one clear responsibility.
- **OCP**: Extend behavior via protocol implementations and `enum` variants rather than editing existing callers.
- **LSP**: All `TrapAnalyzerProtocol` or `VaultStoreProtocol` implementations must fulfill identical semantic contracts.
- **ISP**: Prefer narrow 1–3 method `Sendable` protocols (`TrapAnalyzerProtocol`, `VaultStoreProtocol`, `ReminderSchedulerProtocol`, `ImageTextExtractorProtocol`).
- **DIP**: Inject dependencies through initializers; never reach into global mutable singletons from views or view models.

## 3. DRY & Zero-Bloat Rule
- Reuse shared `Theme`, `TrapCardView`, and `TrapCardRenderer` across the main app and Share Extension.
- Centralize error types (`FinePrintError`) and formatting helpers.
- Do NOT introduce third-party DI frameworks, codegen, or trivial 1-line pass-through UseCase wrappers unless coordinating 2+ services.
