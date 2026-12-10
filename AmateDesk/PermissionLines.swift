import Foundation

/// The permission rows of the menu. A menu shows rows that cannot be chosen in grey and may drop
/// their symbols, so each row says in words whether the permission is allowed.
enum PermissionLines {
  static func lines(_ permissions: DeskPermissions?, allowedInBackground: Bool) -> [LocalizedStringResource] {
    var lines: [LocalizedStringResource] = []
    if let permissions {
      lines.append(permissions.accessibility ? "Accessibility: Allowed" : "Accessibility: Not Allowed")
      lines.append(permissions.screenRecording ? "Screen Recording: Allowed" : "Screen Recording: Not Allowed")
    }
    lines.append(
      allowedInBackground ? "Running in the Background: Allowed" : "Running in the Background: Not Allowed")
    return lines
  }

  /// Names the menu items that fix a missing permission. "Allow in the Background" shows only when
  /// running in the background is not allowed, so it needs no hint.
  static func hint(_ permissions: DeskPermissions?) -> LocalizedStringResource? {
    guard let permissions, !permissions.allGranted else { return nil }
    return "To allow, choose “Ask for Permissions…” or “Open Privacy & Security Settings”."
  }
}
