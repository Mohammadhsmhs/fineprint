import Foundation

public enum SecretsLoader {
    public static func geminiAPIKey(bundle: Bundle = .main) -> String? {
        guard
            let url = bundle.url(forResource: "Secrets", withExtension: "plist"),
            let data = try? Data(contentsOf: url),
            let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            let rawKey = plist["GEMINI_API_KEY"] as? String
        else {
            return nil
        }
        let trimmed = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.hasPrefix("YOUR_") else {
            return nil
        }
        return trimmed
    }
}
