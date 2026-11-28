import Foundation
import os

public enum AsyncTimeout {
    public static func run<T: Sendable>(
        seconds: Double,
        operation: @escaping @Sendable () async throws -> T
    ) async throws -> T {
        try await withCheckedThrowingContinuation { continuation in
            let state = OSAllocatedUnfairLock<(
                continuation: CheckedContinuation<T, Error>?,
                result: Result<T, Error>?
            )>(initialState: (continuation, nil))

            let finish: @Sendable (Result<T, Error>) -> Void = { outcome in
                let cont = state.withLock { box -> CheckedContinuation<T, Error>? in
                    if let pending = box.continuation {
                        box.continuation = nil
                        return pending
                    }
                    if box.result == nil {
                        box.result = outcome
                    }
                    return nil
                }
                cont?.resume(with: outcome)
            }

            let workTask = Task.detached {
                do {
                    let value = try await operation()
                    finish(.success(value))
                } catch {
                    finish(.failure(error))
                }
            }

            let timerTask = Task.detached {
                try? await Task.sleep(for: .seconds(seconds))
                workTask.cancel()
                finish(.failure(FinePrintError.analyzerUnavailable))
            }

            Task.detached {
                _ = await workTask.result
                timerTask.cancel()
            }
        }
    }
}
