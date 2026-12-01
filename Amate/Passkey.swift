import AmateCore
import AuthenticationServices
import UIKit

enum PasskeyError: Error {
  case busy
  case unexpectedCredential
  /// The person closed the passkey sheet.
  case canceled
}

/// Signs rust-idp's approval challenge with a passkey on this device or a nearby one.
@MainActor
final class Passkey: NSObject, ASAuthorizationControllerDelegate,
  ASAuthorizationControllerPresentationContextProviding
{
  private var continuation: CheckedContinuation<PasskeyAssertion, any Error>?
  private var controller: ASAuthorizationController?

  func assert(_ options: AssertionOptions) async throws -> PasskeyAssertion {
    guard continuation == nil else { throw PasskeyError.busy }
    let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(
      relyingPartyIdentifier: options.relyingParty)
    let request = provider.createCredentialAssertionRequest(challenge: options.challenge)
    // rust-idp refuses an approval without user verification.
    request.userVerificationPreference = .required
    request.allowedCredentials = options.allowedCredentials.map {
      ASAuthorizationPlatformPublicKeyCredentialDescriptor(credentialID: $0)
    }
    let controller = ASAuthorizationController(authorizationRequests: [request])
    controller.delegate = self
    controller.presentationContextProvider = self
    return try await withCheckedThrowingContinuation { continuation in
      self.continuation = continuation
      self.controller = controller
      controller.performRequests()
    }
  }

  private func finish(_ result: Result<PasskeyAssertion, any Error>) {
    controller = nil
    continuation?.resume(with: result)
    continuation = nil
  }

  func authorizationController(
    controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization
  ) {
    guard
      let credential = authorization.credential
        as? ASAuthorizationPlatformPublicKeyCredentialAssertion
    else {
      finish(.failure(PasskeyError.unexpectedCredential))
      return
    }
    finish(
      .success(
        PasskeyAssertion(
          credentialID: credential.credentialID, clientDataJSON: credential.rawClientDataJSON,
          authenticatorData: credential.rawAuthenticatorData, signature: credential.signature,
          userID: credential.userID)))
  }

  func authorizationController(
    controller: ASAuthorizationController, didCompleteWithError error: any Error
  ) {
    let error = error as NSError
    if error.domain == ASAuthorizationErrorDomain,
      error.code == ASAuthorizationError.Code.canceled.rawValue
    {
      finish(.failure(PasskeyError.canceled))
    } else {
      finish(.failure(error))
    }
  }

  func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
    UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows).first(where: \.isKeyWindow) ?? ASPresentationAnchor()
  }
}
