// swiftlint:disable all
// Generated using SwiftGen — https://github.com/SwiftGen/SwiftGen

import Foundation

// swiftlint:disable superfluous_disable_command file_length implicit_return

// MARK: - Strings

// swiftlint:disable explicit_type_interface function_parameter_count identifier_name line_length
// swiftlint:disable nesting type_body_length type_name vertical_whitespace_opening_braces
internal nonisolated enum SL10n {
  /// Attach
  internal static var a11yAttach: String { return SL10n.tr("Select", "a11y_attach") }
  /// Back
  internal static var a11yBack: String { return SL10n.tr("Select", "a11y_back") }
  /// Muted
  internal static var a11yMuted: String { return SL10n.tr("Select", "a11y_muted") }
  /// Pinned
  internal static var a11yPinned: String { return SL10n.tr("Select", "a11y_pinned") }
  /// Read
  internal static var a11yRead: String { return SL10n.tr("Select", "a11y_read") }
  /// Record a voice message
  internal static var a11yRecordVoice: String { return SL10n.tr("Select", "a11y_record_voice") }
  /// Send
  internal static var a11ySend: String { return SL10n.tr("Select", "a11y_send") }
  /// Video call
  internal static var a11yVideoCall: String { return SL10n.tr("Select", "a11y_video_call") }
  /// Join
  internal static var actionJoin: String { return SL10n.tr("Select", "action_join") }
  /// Open
  internal static var actionOpen: String { return SL10n.tr("Select", "action_open") }
  /// Ask to join
  internal static var actionSendJoinRequest: String { return SL10n.tr("Select", "action_send_join_request") }
  /// Message privately
  internal static var actionWritePrivately: String { return SL10n.tr("Select", "action_write_privately") }
  /// edited %1$@
  internal static func commonEditedTime(_ p1: Any) -> String {
    return SL10n.tr("Select", "common_edited_time", String(describing: p1))
  }
  /// Rejected
  internal static var commonJoinRequestRejected: String { return SL10n.tr("Select", "common_join_request_rejected") }
  /// Request sent
  internal static var commonJoinRequestSent: String { return SL10n.tr("Select", "common_join_request_sent") }
  /// Admin
  internal static var commonRoleAdmin: String { return SL10n.tr("Select", "common_role_admin") }
  /// Manager
  internal static var commonRoleManager: String { return SL10n.tr("Select", "common_role_manager") }
  /// Model
  internal static var commonRoleModel: String { return SL10n.tr("Select", "common_role_model") }
  /// Moderator
  internal static var commonRoleModerator: String { return SL10n.tr("Select", "common_role_moderator") }
  /// Select
  internal static var screenSelectHomePlaceholderTitle: String { return SL10n.tr("Select", "screen_select_home_placeholder_title") }
}
// swiftlint:enable explicit_type_interface function_parameter_count identifier_name line_length
// swiftlint:enable nesting type_body_length type_name vertical_whitespace_opening_braces

// MARK: - Implementation Details

nonisolated extension SL10n {
  static func tr(_ table: String, _ key: String, _ args: CVarArg...) -> String {
    // Use preferredLocalizations to get a language that is in the bundle and the user's preferred list of languages.
    let languages = Bundle.overrideLocalizations ?? Bundle.app.preferredLocalizations

    for language in languages {
      if let translation = trIn(language, table, key, args) {
        return translation
      }
    }
    return Bundle.app.developmentLocalization.flatMap { trIn($0, table, key, args) } ?? key
  }

  private static func trIn(_ language: String, _ table: String, _ key: String, _ args: CVarArg...) -> String? {
    guard let bundle = Bundle.lprojBundle(for: language) else { return nil }
    let format = NSLocalizedString(key, tableName: table, bundle: bundle, comment: "")
    let translation = String(format: format, locale: Locale(identifier: language), arguments: args)
    guard translation != key, 
          translation != "\(key) \(key)" // Handle double pseudo for tests
      else { 
        return nil 
      }
    return translation
  }
}

// swiftlint:enable all
