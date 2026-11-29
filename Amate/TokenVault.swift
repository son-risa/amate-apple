// Adapted from yc-software/qm ios/QM/SessionVault.swift at 6aded70 (MIT, see upstream/LICENSE-qm).
// Changed: stores rust-idp's tokens as JSON under amate's own service name.
import AmateCore
import Foundation
import Security

enum TokenVaultError: Error {
  case writeFailed(OSStatus)
}

struct TokenVault {
  private var query: [String: Any] {
    [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: "jp.co.sonrisa.amate.tokens",
      kSecAttrAccount as String: "rust-idp",
    ]
  }

  func read() -> Tokens? {
    var request = query
    request[kSecReturnData as String] = true
    request[kSecMatchLimit as String] = kSecMatchLimitOne
    var result: CFTypeRef?
    guard SecItemCopyMatching(request as CFDictionary, &result) == errSecSuccess,
      let data = result as? Data
    else { return nil }
    return try? JSONDecoder().decode(Tokens.self, from: data)
  }

  func write(_ tokens: Tokens) throws {
    let data = try JSONEncoder().encode(tokens)
    let status = SecItemUpdate(
      query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
    if status == errSecItemNotFound {
      var request = query
      request[kSecValueData as String] = data
      request[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
      let added = SecItemAdd(request as CFDictionary, nil)
      guard added == errSecSuccess else { throw TokenVaultError.writeFailed(added) }
    } else if status != errSecSuccess {
      throw TokenVaultError.writeFailed(status)
    }
  }

  func delete() { SecItemDelete(query as CFDictionary) }
}
