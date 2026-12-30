import Security
import XCTest

@testable import Amate

/// On the Mac, the portal session and the list of signed-in workspaces are saved in and read from
/// the data protection keychain, not the file-based keychain (RD-141). The tests look at the
/// queries only; they do not touch a keychain.
final class SessionKeychainTests: XCTestCase {
  private let flag = kSecUseDataProtectionKeychain as String

  func testTheSessionIsSavedInTheDataProtectionKeychain() {
    let query = SessionVault(account: "workspace").keychainQuery(dataProtection: true)
    XCTAssertEqual(query[flag] as? Bool, true)
  }

  func testTheListOfWorkspacesIsReadFromTheDataProtectionKeychain() {
    let request = SessionVault.accountsRequest(dataProtection: true)
    XCTAssertEqual(request[flag] as? Bool, true)
  }

  /// The list and the items must be in the same keychain, or a saved session is never listed.
  func testTheListAndTheItemsNameTheSameKeychain() {
    for dataProtection in [true, false] {
      let query = SessionVault(account: "workspace").keychainQuery(dataProtection: dataProtection)
      let request = SessionVault.accountsRequest(dataProtection: dataProtection)
      XCTAssertEqual(query[flag] as? Bool, request[flag] as? Bool)
    }
  }

  func testTheFileBasedKeychainIsUsedOnlyWhenAskedFor() {
    XCTAssertNil(SessionVault(account: "workspace").keychainQuery(dataProtection: false)[flag])
    XCTAssertNil(SessionVault.accountsRequest(dataProtection: false)[flag])
  }
}
