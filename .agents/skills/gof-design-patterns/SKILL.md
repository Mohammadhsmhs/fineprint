---
name: gof-design-patterns
description: Guides idiomatic Swift Gang-of-Four design patterns when designing service boundaries, wrapping Apple frameworks, modeling UI state machines, or refactoring conditional logic.
---

# Swift GoF Design Patterns

Apply a pattern only when it isolates a framework boundary, eliminates duplication, or guarantees exhaustive state handling.

## Creational
- **Factory**: Use `.toDomain()` mappers on DTOs/`@Generable` models and static sample builders (`AnalysisPrompt.samples`) to construct domain types cleanly. Avoid global mutable Singletons; inject dependencies via initializers.

## Structural
- **Adapter**: Wrap Apple frameworks (`VisionImageExtractor`, `EventKitReminderService`, `AppleIntelligenceAnalyzer`) behind pure Domain protocols.
- **Decorator**: Layer resilience, truncation, or logging around a protocol without modifying callers.
- **Facade**: Unify multi-step pipelines (input extraction → downsampled OCR → analysis → vault save) behind concise orchestrators (`VaultViewModel`, `ShareSheetView`).

## Behavioral
- **Strategy**: Swap `TrapAnalyzerProtocol` implementations (`AppleIntelligenceAnalyzer`, `GeminiFlashAnalyzer`, `HeuristicTrapAnalyzer`) seamlessly.
- **Chain of Responsibility**: `ResilientTrapAnalyzer` cascades Strategy 1 (Apple Intelligence) → Strategy 2 (Gemini Flash) → Strategy 3 (offline Heuristic) until one succeeds.
- **State**: Model async flows with explicit `enum` states + associated values and exhaustive `switch` in SwiftUI.
- **Observer**: Use Swift `@Observable` on `@MainActor` view models for reactive UI updates.
