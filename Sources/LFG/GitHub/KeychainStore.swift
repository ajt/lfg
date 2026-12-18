import Foundation
import Security

/// Stores the user's personal access token in the login keychain.
enum KeychainStore {
  enum Failure: LocalizedError {
    case status(OSStatus)

    var errorDescription: String? {
      switch self {
      case .status(let status):
        let detail = SecCopyErrorMessageString(status, nil) as String?
        return "Keychain error: \(detail ?? String(status))"
      }
    }
  }

  static func read() -> String? {
    var query = baseQuery
    query[kSecReturnData] = true
    query[kSecMatchLimit] = kSecMatchLimitOne

    var item: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
      let data = item as? Data,
      let token = String(data: data, encoding: .utf8),
      !token.isEmpty
    else {
      return nil
    }
    return token
  }

  static func save(_ token: String) throws {
    delete()
    var query = baseQuery
    query[kSecValueData] = Data(token.utf8)
    let status = SecItemAdd(query as CFDictionary, nil)
    guard status == errSecSuccess else {
      throw Failure.status(status)
    }
  }

  static func delete() {
    SecItemDelete(baseQuery as CFDictionary)
  }

  private static var baseQuery: [CFString: Any] {
    [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: "dev.lfg.notifier",
      kSecAttrAccount: "github-token",
    ]
  }
}
