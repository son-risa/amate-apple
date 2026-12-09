import Security
import XCTest

/// Records whether this build can write to the data protection keychain, without failing.
/// The Mac app keeps its session in the data protection keychain, which needs a signed application
/// identifier; CI's ad-hoc build lacks one, so its tests use the file-based keychain (AMATE_FILE_KEYCHAIN).
final class KeychainProbeTests: XCTestCase {
  func testRecordDataProtectionKeychainWrite() {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: "jp.co.sonrisa.amate.keychain-probe",
      kSecAttrAccount as String: UUID().uuidString,
      kSecUseDataProtectionKeychain as String: true,
    ]
    var item = query
    item[kSecValueData as String] = Data("probe".utf8)
    item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    let status = SecItemAdd(item as CFDictionary, nil)
    if status == errSecSuccess { SecItemDelete(query as CFDictionary) }
    let text = SecCopyErrorMessageString(status, nil) as String? ?? ""
    let line = "KEYCHAIN-PROBE data protection keychain SecItemAdd: OSStatus \(status) (\(text))"
    print(line)
    let attachment = XCTAttachment(string: line)
    attachment.lifetime = .keepAlways
    add(attachment)
  }
}
