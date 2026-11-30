import Foundation
import Security
import LocalAuthentication

enum OpenAIKeyStore {
    private static var query: [String: Any] { [kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "local.tinyme.companion.openai", kSecAttrAccount as String: "image-generation"] }
    static func exists() -> Bool {
        var query = Self.query; query[kSecReturnAttributes as String] = true
        let context = LAContext(); context.interactionNotAllowed = true
        query[kSecUseAuthenticationContext as String] = context
        return SecItemCopyMatching(query as CFDictionary, nil) == errSecSuccess
    }
    static func read() throws -> String {
        var query = Self.query; query[kSecReturnData as String] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data, let key = String(data: data, encoding: .utf8) else { throw KeyStoreError(status: status) }
        return key
    }
    static func save(_ value: String) throws {
        let value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard value.hasPrefix("sk-"), value.count > 20, !value.contains(where: { $0.isWhitespace || $0.isNewline }) else { throw KeyStoreError(status: errSecParam) }
        let attributes: [String: Any] = [kSecValueData as String: Data(value.utf8)]
        var status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var item = query; item.merge(attributes) { _, new in new }
            item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            status = SecItemAdd(item as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw KeyStoreError(status: status) }
    }
    static func remove() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw KeyStoreError(status: status) }
    }
}

private struct KeyStoreError: LocalizedError {
    let status: OSStatus
    var errorDescription: String? {
        if status == errSecParam { return "Paste a valid OpenAI API key beginning with sk-. The key is stored only in macOS Keychain." }
        return "macOS Keychain couldn't complete this action (\(status)). Unlock or allow access to your login Keychain and try again."
    }
}

/// Prevent redirects from moving an authenticated request to another destination.
final class OpenAINoRedirectDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
