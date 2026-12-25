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
  /// Accept: %1$@
  internal static func a11ySelectAccept(_ p1: Any) -> String {
    return SL10n.tr("Select", "a11y_select_accept", String(describing: p1))
  }
  /// Assign: %1$@
  internal static func a11ySelectAssign(_ p1: Any) -> String {
    return SL10n.tr("Select", "a11y_select_assign", String(describing: p1))
  }
  /// Block: %1$@
  internal static func a11ySelectBlock(_ p1: Any) -> String {
    return SL10n.tr("Select", "a11y_select_block", String(describing: p1))
  }
  /// Cancel editing
  internal static var a11ySelectCancelEditing: String { return SL10n.tr("Select", "a11y_select_cancel_editing") }
  /// Cancel reply
  internal static var a11ySelectCancelReply: String { return SL10n.tr("Select", "a11y_select_cancel_reply") }
  /// Add %1$@ to my cities
  internal static func a11ySelectCityAddMine(_ p1: Any) -> String {
    return SL10n.tr("Select", "a11y_select_city_add_mine", String(describing: p1))
  }
  /// Remove %1$@ from my cities
  internal static func a11ySelectCityRemoveMine(_ p1: Any) -> String {
    return SL10n.tr("Select", "a11y_select_city_remove_mine", String(describing: p1))
  }
  /// Clear search
  internal static var a11ySelectClearSearch: String { return SL10n.tr("Select", "a11y_select_clear_search") }
  /// Decline the complaint: %1$@
  internal static func a11ySelectComplaintDecline(_ p1: Any) -> String {
    return SL10n.tr("Select", "a11y_select_complaint_decline", String(describing: p1))
  }
  /// Decline: %1$@
  internal static func a11ySelectDecline(_ p1: Any) -> String {
    return SL10n.tr("Select", "a11y_select_decline", String(describing: p1))
  }
  /// Encrypted
  internal static var a11ySelectEncrypted: String { return SL10n.tr("Select", "a11y_select_encrypted") }
  /// In reply to %1$@: %2$@
  internal static func a11ySelectInReplyTo(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "a11y_select_in_reply_to", String(describing: p1), String(describing: p2))
  }
  /// Invite: %1$@
  internal static func a11ySelectInvite(_ p1: Any) -> String {
    return SL10n.tr("Select", "a11y_select_invite", String(describing: p1))
  }
  /// Message actions
  internal static var a11ySelectMessageMenu: String { return SL10n.tr("Select", "a11y_select_message_menu") }
  /// New messages: %1$d
  internal static func a11ySelectNewMessages(_ p1: Int) -> String {
    return SL10n.tr("Select", "a11y_select_new_messages", p1)
  }
  /// Open the profile of %1$@
  internal static func a11ySelectOpenProfile(_ p1: Any) -> String {
    return SL10n.tr("Select", "a11y_select_open_profile", String(describing: p1))
  }
  /// Actions: %1$@
  internal static func a11ySelectPersonActions(_ p1: Any) -> String {
    return SL10n.tr("Select", "a11y_select_person_actions", String(describing: p1))
  }
  /// Jump to the newest messages
  internal static var a11ySelectScrollToBottom: String { return SL10n.tr("Select", "a11y_select_scroll_to_bottom") }
  /// Sending
  internal static var a11ySelectSending: String { return SL10n.tr("Select", "a11y_select_sending") }
  /// Stop recording
  internal static var a11ySelectStopRecording: String { return SL10n.tr("Select", "a11y_select_stop_recording") }
  /// Unblock: %1$@
  internal static func a11ySelectUnblock(_ p1: Any) -> String {
    return SL10n.tr("Select", "a11y_select_unblock", String(describing: p1))
  }
  /// %1$@, %2$d of %3$d
  internal static func a11ySelectUploadFile(_ p1: Any, _ p2: Int, _ p3: Int) -> String {
    return SL10n.tr("Select", "a11y_select_upload_file", String(describing: p1), p2, p3)
  }
  /// Message: %1$@
  internal static func a11ySelectWrite(_ p1: Any) -> String {
    return SL10n.tr("Select", "a11y_select_write", String(describing: p1))
  }
  /// Send
  internal static var a11ySend: String { return SL10n.tr("Select", "a11y_send") }
  /// Video call
  internal static var a11yVideoCall: String { return SL10n.tr("Select", "a11y_video_call") }
  /// Join
  internal static var actionJoin: String { return SL10n.tr("Select", "action_join") }
  /// Open
  internal static var actionOpen: String { return SL10n.tr("Select", "action_open") }
  /// Accept
  internal static var actionSelectAccept: String { return SL10n.tr("Select", "action_select_accept") }
  /// Add
  internal static var actionSelectAdd: String { return SL10n.tr("Select", "action_select_add") }
  /// Add city
  internal static var actionSelectAddCity: String { return SL10n.tr("Select", "action_select_add_city") }
  /// Allow access
  internal static var actionSelectAllowAccess: String { return SL10n.tr("Select", "action_select_allow_access") }
  /// Assign
  internal static var actionSelectAssign: String { return SL10n.tr("Select", "action_select_assign") }
  /// Add a moderator
  internal static var actionSelectAssignModerator: String { return SL10n.tr("Select", "action_select_assign_moderator") }
  /// Block
  internal static var actionSelectBlock: String { return SL10n.tr("Select", "action_select_block") }
  /// Call
  internal static var actionSelectCall: String { return SL10n.tr("Select", "action_select_call") }
  /// Cancel
  internal static var actionSelectCancel: String { return SL10n.tr("Select", "action_select_cancel") }
  /// Cancel recording
  internal static var actionSelectCancelRecording: String { return SL10n.tr("Select", "action_select_cancel_recording") }
  /// Change the key
  internal static var actionSelectChangeKey: String { return SL10n.tr("Select", "action_select_change_key") }
  /// Check the key
  internal static var actionSelectCheckKey: String { return SL10n.tr("Select", "action_select_check_key") }
  /// Choose
  internal static var actionSelectChoose: String { return SL10n.tr("Select", "action_select_choose") }
  /// Close
  internal static var actionSelectClose: String { return SL10n.tr("Select", "action_select_close") }
  /// Confirm
  internal static var actionSelectConfirm: String { return SL10n.tr("Select", "action_select_confirm") }
  /// Contact support
  internal static var actionSelectContactSupport: String { return SL10n.tr("Select", "action_select_contact_support") }
  /// Continue
  internal static var actionSelectContinue: String { return SL10n.tr("Select", "action_select_continue") }
  /// Continue the reset
  internal static var actionSelectContinueReset: String { return SL10n.tr("Select", "action_select_continue_reset") }
  /// Copy
  internal static var actionSelectCopy: String { return SL10n.tr("Select", "action_select_copy") }
  /// Copy
  internal static var actionSelectCopyMessage: String { return SL10n.tr("Select", "action_select_copy_message") }
  /// Create
  internal static var actionSelectCreate: String { return SL10n.tr("Select", "action_select_create") }
  /// Create group
  internal static var actionSelectCreateGroup: String { return SL10n.tr("Select", "action_select_create_group") }
  /// Decline
  internal static var actionSelectDecline: String { return SL10n.tr("Select", "action_select_decline") }
  /// Delete account
  internal static var actionSelectDeleteAccount: String { return SL10n.tr("Select", "action_select_delete_account") }
  /// Done
  internal static var actionSelectDone: String { return SL10n.tr("Select", "action_select_done") }
  /// Don’t save
  internal static var actionSelectDontSave: String { return SL10n.tr("Select", "action_select_dont_save") }
  /// Edit
  internal static var actionSelectEdit: String { return SL10n.tr("Select", "action_select_edit") }
  /// Forward
  internal static var actionSelectForward: String { return SL10n.tr("Select", "action_select_forward") }
  /// Get code
  internal static var actionSelectGetCode: String { return SL10n.tr("Select", "action_select_get_code") }
  /// Got it
  internal static var actionSelectGotIt: String { return SL10n.tr("Select", "action_select_got_it") }
  /// Hide
  internal static var actionSelectHide: String { return SL10n.tr("Select", "action_select_hide") }
  /// Ignore
  internal static var actionSelectIgnore: String { return SL10n.tr("Select", "action_select_ignore") }
  /// Invite
  internal static var actionSelectInvite: String { return SL10n.tr("Select", "action_select_invite") }
  /// Join
  internal static var actionSelectJoin: String { return SL10n.tr("Select", "action_select_join") }
  /// Join
  internal static var actionSelectJoinCall: String { return SL10n.tr("Select", "action_select_join_call") }
  /// Leave
  internal static var actionSelectLeave: String { return SL10n.tr("Select", "action_select_leave") }
  /// Leave group
  internal static var actionSelectLeaveGroup: String { return SL10n.tr("Select", "action_select_leave_group") }
  /// Mark as read
  internal static var actionSelectMarkAsRead: String { return SL10n.tr("Select", "action_select_mark_as_read") }
  /// More
  internal static var actionSelectMore: String { return SL10n.tr("Select", "action_select_more") }
  /// Mute
  internal static var actionSelectMute: String { return SL10n.tr("Select", "action_select_mute") }
  /// New chat
  internal static var actionSelectNewChat: String { return SL10n.tr("Select", "action_select_new_chat") }
  /// Not now
  internal static var actionSelectNotNow: String { return SL10n.tr("Select", "action_select_not_now") }
  /// Open chat
  internal static var actionSelectOpenChat: String { return SL10n.tr("Select", "action_select_open_chat") }
  /// Open groups
  internal static var actionSelectOpenGroups: String { return SL10n.tr("Select", "action_select_open_groups") }
  /// Open WhatsApp
  internal static var actionSelectOpenWhatsapp: String { return SL10n.tr("Select", "action_select_open_whatsapp") }
  /// Paste the key
  internal static var actionSelectPasteKey: String { return SL10n.tr("Select", "action_select_paste_key") }
  /// Pin
  internal static var actionSelectPin: String { return SL10n.tr("Select", "action_select_pin") }
  /// Another reaction
  internal static var actionSelectReact: String { return SL10n.tr("Select", "action_select_react") }
  /// Remove
  internal static var actionSelectRemove: String { return SL10n.tr("Select", "action_select_remove") }
  /// Change cover
  internal static var actionSelectReplaceCover: String { return SL10n.tr("Select", "action_select_replace_cover") }
  /// Reply
  internal static var actionSelectReply: String { return SL10n.tr("Select", "action_select_reply") }
  /// Report
  internal static var actionSelectReport: String { return SL10n.tr("Select", "action_select_report") }
  /// Send the code again
  internal static var actionSelectResendCode: String { return SL10n.tr("Select", "action_select_resend_code") }
  /// Retry
  internal static var actionSelectRetry: String { return SL10n.tr("Select", "action_select_retry") }
  /// Remove as moderator
  internal static var actionSelectRevoke: String { return SL10n.tr("Select", "action_select_revoke") }
  /// Save
  internal static var actionSelectSave: String { return SL10n.tr("Select", "action_select_save") }
  /// Save the key
  internal static var actionSelectSaveKey: String { return SL10n.tr("Select", "action_select_save_key") }
  /// Send
  internal static var actionSelectSendReport: String { return SL10n.tr("Select", "action_select_send_report") }
  /// Send request
  internal static var actionSelectSendRequest: String { return SL10n.tr("Select", "action_select_send_request") }
  /// Show
  internal static var actionSelectShow: String { return SL10n.tr("Select", "action_select_show") }
  /// Sign in
  internal static var actionSelectSignIn: String { return SL10n.tr("Select", "action_select_sign_in") }
  /// Sign in again
  internal static var actionSelectSignInAgain: String { return SL10n.tr("Select", "action_select_sign_in_again") }
  /// Sign out
  internal static var actionSelectSignOut: String { return SL10n.tr("Select", "action_select_sign_out") }
  /// Sign out now
  internal static var actionSelectSignOutNow: String { return SL10n.tr("Select", "action_select_sign_out_now") }
  /// Sign out without a key
  internal static var actionSelectSignOutWithoutKey: String { return SL10n.tr("Select", "action_select_sign_out_without_key") }
  /// Skip
  internal static var actionSelectSkip: String { return SL10n.tr("Select", "action_select_skip") }
  /// Start verification
  internal static var actionSelectStartVerification: String { return SL10n.tr("Select", "action_select_start_verification") }
  /// Stay
  internal static var actionSelectStay: String { return SL10n.tr("Select", "action_select_stay") }
  /// Terms of service
  internal static var actionSelectTerms: String { return SL10n.tr("Select", "action_select_terms") }
  /// They don't match
  internal static var actionSelectTheyDontMatch: String { return SL10n.tr("Select", "action_select_they_dont_match") }
  /// They match
  internal static var actionSelectTheyMatch: String { return SL10n.tr("Select", "action_select_they_match") }
  /// Unblock
  internal static var actionSelectUnblock: String { return SL10n.tr("Select", "action_select_unblock") }
  /// Unmute
  internal static var actionSelectUnmute: String { return SL10n.tr("Select", "action_select_unmute") }
  /// Unpin
  internal static var actionSelectUnpin: String { return SL10n.tr("Select", "action_select_unpin") }
  /// Wait
  internal static var actionSelectWait: String { return SL10n.tr("Select", "action_select_wait") }
  /// Withdraw request
  internal static var actionSelectWithdrawRequest: String { return SL10n.tr("Select", "action_select_withdraw_request") }
  /// Withdraw verification
  internal static var actionSelectWithdrawVerification: String { return SL10n.tr("Select", "action_select_withdraw_verification") }
  /// Message
  internal static var actionSelectWrite: String { return SL10n.tr("Select", "action_select_write") }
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
  /// Member
  internal static var commonRoleMember: String { return SL10n.tr("Select", "common_role_member") }
  /// Model
  internal static var commonRoleModel: String { return SL10n.tr("Select", "common_role_model") }
  /// Moderator
  internal static var commonRoleModerator: String { return SL10n.tr("Select", "common_role_moderator") }
  /// Superuser
  internal static var commonRoleSuperuser: String { return SL10n.tr("Select", "common_role_superuser") }
  /// United States
  internal static var commonSelectCountryUs: String { return SL10n.tr("Select", "common_select_country_us") }
  /// %1$@, %2$@
  internal static func commonSelectDateTime(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "common_select_date_time", String(describing: p1), String(describing: p2))
  }
  /// Couldn't load the photo. Try again.
  internal static var commonSelectErrorPhoto: String { return SL10n.tr("Select", "common_select_error_photo") }
  /// Can't reach the server. Check your internet connection and try again.
  internal static var commonSelectErrorServerUnavailable: String { return SL10n.tr("Select", "common_select_error_server_unavailable") }
  /// Error
  internal static var commonSelectErrorTitle: String { return SL10n.tr("Select", "common_select_error_title") }
  /// Search
  internal static var commonSelectSearch: String { return SL10n.tr("Select", "common_select_search") }
  /// Today
  internal static var commonSelectToday: String { return SL10n.tr("Select", "common_select_today") }
  /// Yesterday
  internal static var commonSelectYesterday: String { return SL10n.tr("Select", "common_select_yesterday") }
  /// Access to Select is closed because the terms of service were broken.
  internal static var screenSelectAccountBlockedMessage: String { return SL10n.tr("Select", "screen_select_account_blocked_message") }
  /// Account blocked
  internal static var screenSelectAccountBlockedTitle: String { return SL10n.tr("Select", "screen_select_account_blocked_title") }
  /// City added
  internal static var screenSelectAuditCityCreate: String { return SL10n.tr("Select", "screen_select_audit_city_create") }
  /// City changed
  internal static var screenSelectAuditCityUpdate: String { return SL10n.tr("Select", "screen_select_audit_city_update") }
  /// Complaint attachment viewed
  internal static var screenSelectAuditComplaintAttachment: String { return SL10n.tr("Select", "screen_select_audit_complaint_attachment") }
  /// Complaint status changed
  internal static var screenSelectAuditComplaintStatus: String { return SL10n.tr("Select", "screen_select_audit_complaint_status") }
  /// Complaint viewed
  internal static var screenSelectAuditComplaintView: String { return SL10n.tr("Select", "screen_select_audit_complaint_view") }
  /// Group admin assigned
  internal static var screenSelectAuditGroupAdmin: String { return SL10n.tr("Select", "screen_select_audit_group_admin") }
  /// Group created
  internal static var screenSelectAuditGroupCreate: String { return SL10n.tr("Select", "screen_select_audit_group_create") }
  /// Member removed from a group
  internal static var screenSelectAuditGroupRemove: String { return SL10n.tr("Select", "screen_select_audit_group_remove") }
  /// Room shut down
  internal static var screenSelectAuditRoomShutdown: String { return SL10n.tr("Select", "screen_select_audit_room_shutdown") }
  /// Platform settings changed
  internal static var screenSelectAuditSettingsUpdate: String { return SL10n.tr("Select", "screen_select_audit_settings_update") }
  /// User blocked
  internal static var screenSelectAuditUserBlock: String { return SL10n.tr("Select", "screen_select_audit_user_block") }
  /// Account deleted
  internal static var screenSelectAuditUserDelete: String { return SL10n.tr("Select", "screen_select_audit_user_delete") }
  /// Role changed
  internal static var screenSelectAuditUserRole: String { return SL10n.tr("Select", "screen_select_audit_user_role") }
  /// Role “%1$@” given
  internal static func screenSelectAuditUserRoleTo(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_audit_user_role_to", String(describing: p1))
  }
  /// Superuser granted
  internal static var screenSelectAuditUserSuperuserGrant: String { return SL10n.tr("Select", "screen_select_audit_user_superuser_grant") }
  /// Superuser revoked
  internal static var screenSelectAuditUserSuperuserRevoke: String { return SL10n.tr("Select", "screen_select_audit_user_superuser_revoke") }
  /// User unblocked
  internal static var screenSelectAuditUserUnblock: String { return SL10n.tr("Select", "screen_select_audit_user_unblock") }
  /// You have no chats in this city yet
  internal static var screenSelectChatsEmptyCityTitle: String { return SL10n.tr("Select", "screen_select_chats_empty_city_title") }
  /// Open a group in your city or message someone directly
  internal static var screenSelectChatsEmptyMessage: String { return SL10n.tr("Select", "screen_select_chats_empty_message") }
  /// No chats yet
  internal static var screenSelectChatsEmptyTitle: String { return SL10n.tr("Select", "screen_select_chats_empty_title") }
  /// All cities
  internal static var screenSelectCityAll: String { return SL10n.tr("Select", "screen_select_city_all") }
  /// All
  internal static var screenSelectCityFilterAll: String { return SL10n.tr("Select", "screen_select_city_filter_all") }
  /// Plural format key: "%#@count@"
  internal static func screenSelectCityGroups(_ p1: Int) -> String {
    return SL10n.tr("Select", "screen_select_city_groups", p1)
  }
  /// My cities
  internal static var screenSelectCityMine: String { return SL10n.tr("Select", "screen_select_city_mine") }
  /// No groups
  internal static var screenSelectCityNoGroups: String { return SL10n.tr("Select", "screen_select_city_no_groups") }
  /// Find a city
  internal static var screenSelectCitySearch: String { return SL10n.tr("Select", "screen_select_city_search") }
  /// City
  internal static var screenSelectCityTitle: String { return SL10n.tr("Select", "screen_select_city_title") }
  /// Adding a caption
  internal static var screenSelectComposerAddingCaption: String { return SL10n.tr("Select", "screen_select_composer_adding_caption") }
  /// Attachment
  internal static var screenSelectComposerAttachment: String { return SL10n.tr("Select", "screen_select_composer_attachment") }
  /// Camera
  internal static var screenSelectComposerCamera: String { return SL10n.tr("Select", "screen_select_composer_camera") }
  /// Editing
  internal static var screenSelectComposerEditing: String { return SL10n.tr("Select", "screen_select_composer_editing") }
  /// Editing the caption
  internal static var screenSelectComposerEditingCaption: String { return SL10n.tr("Select", "screen_select_composer_editing_caption") }
  /// File
  internal static var screenSelectComposerFile: String { return SL10n.tr("Select", "screen_select_composer_file") }
  /// Photo
  internal static var screenSelectComposerPhoto: String { return SL10n.tr("Select", "screen_select_composer_photo") }
  /// Photos and videos
  internal static var screenSelectComposerPhotos: String { return SL10n.tr("Select", "screen_select_composer_photos") }
  /// Message
  internal static var screenSelectComposerPlaceholder: String { return SL10n.tr("Select", "screen_select_composer_placeholder") }
  /// Reply: %1$@
  internal static func screenSelectComposerReply(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_composer_reply", String(describing: p1))
  }
  /// Numbers aren’t stored without your consent
  internal static var screenSelectContactsAccessConsent: String { return SL10n.tr("Select", "screen_select_contacts_access_consent") }
  /// Only hashes go to the server
  internal static var screenSelectContactsAccessHashes: String { return SL10n.tr("Select", "screen_select_contacts_access_hashes") }
  /// Select shows which people you know are already here.
  internal static var screenSelectContactsAccessMessage: String { return SL10n.tr("Select", "screen_select_contacts_access_message") }
  /// Access to contacts
  internal static var screenSelectContactsAccessTitle: String { return SL10n.tr("Select", "screen_select_contacts_access_title") }
  /// City
  internal static var screenSelectCreateGroupCity: String { return SL10n.tr("Select", "screen_select_create_group_city") }
  /// Choose
  internal static var screenSelectCreateGroupCityNone: String { return SL10n.tr("Select", "screen_select_create_group_city_none") }
  /// Add a cover
  internal static var screenSelectCreateGroupCover: String { return SL10n.tr("Select", "screen_select_create_group_cover") }
  /// Description
  internal static var screenSelectCreateGroupDescription: String { return SL10n.tr("Select", "screen_select_create_group_description") }
  /// What the group is about
  internal static var screenSelectCreateGroupDescriptionPlaceholder: String { return SL10n.tr("Select", "screen_select_create_group_description_placeholder") }
  /// The group wasn't created. Please try again.
  internal static var screenSelectCreateGroupFailed: String { return SL10n.tr("Select", "screen_select_create_group_failed") }
  /// Group type
  internal static var screenSelectCreateGroupKind: String { return SL10n.tr("Select", "screen_select_create_group_kind") }
  /// People join by request
  internal static var screenSelectCreateGroupKindClosedHint: String { return SL10n.tr("Select", "screen_select_create_group_kind_closed_hint") }
  /// Anyone joins at once, no approval
  internal static var screenSelectCreateGroupKindOpenHint: String { return SL10n.tr("Select", "screen_select_create_group_kind_open_hint") }
  /// Name
  internal static var screenSelectCreateGroupName: String { return SL10n.tr("Select", "screen_select_create_group_name") }
  /// E.g. Dinners downtown
  internal static var screenSelectCreateGroupNamePlaceholder: String { return SL10n.tr("Select", "screen_select_create_group_name_placeholder") }
  /// New group
  internal static var screenSelectCreateGroupTitle: String { return SL10n.tr("Select", "screen_select_create_group_title") }
  /// Media and files
  internal static var screenSelectDmDetailsMedia: String { return SL10n.tr("Select", "screen_select_dm_details_media") }
  /// Contacts only
  internal static var screenSelectDmPolicyContacts: String { return SL10n.tr("Select", "screen_select_dm_policy_contacts") }
  /// Everyone
  internal static var screenSelectDmPolicyEveryone: String { return SL10n.tr("Select", "screen_select_dm_policy_everyone") }
  /// For “Contacts only” your address book is matched with Select weekly, numbers sent as hashes.
  internal static var screenSelectDmPolicyFootnote: String { return SL10n.tr("Select", "screen_select_dm_policy_footnote") }
  /// Everyone in my groups
  internal static var screenSelectDmPolicySharedGroups: String { return SL10n.tr("Select", "screen_select_dm_policy_shared_groups") }
  /// %1$@ is now an admin of the group
  internal static func screenSelectEventAdmin(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_admin", String(describing: p1))
  }
  /// %1$@ banned %2$@ from the group
  internal static func screenSelectEventBan(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_ban", String(describing: p1), String(describing: p2))
  }
  /// %1$@ banned %2$@ from the group: %3$@
  internal static func screenSelectEventBanReason(_ p1: Any, _ p2: Any, _ p3: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_ban_reason", String(describing: p1), String(describing: p2), String(describing: p3))
  }
  /// New group cover
  internal static var screenSelectEventCover: String { return SL10n.tr("Select", "screen_select_event_cover") }
  /// The group cover was removed
  internal static var screenSelectEventCoverRemoved: String { return SL10n.tr("Select", "screen_select_event_cover_removed") }
  /// The group cover was removed
  internal static var screenSelectEventCoverRemovedYou: String { return SL10n.tr("Select", "screen_select_event_cover_removed_you") }
  /// New group cover
  internal static var screenSelectEventCoverYou: String { return SL10n.tr("Select", "screen_select_event_cover_you") }
  /// %1$@ created the group
  internal static func screenSelectEventCreated(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_created", String(describing: p1))
  }
  /// You created the group
  internal static var screenSelectEventCreatedYou: String { return SL10n.tr("Select", "screen_select_event_created_you") }
  /// %1$@ no longer manages the group
  internal static func screenSelectEventDemotedMember(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_demoted_member", String(describing: p1))
  }
  /// %1$@ is now a moderator of the group
  internal static func screenSelectEventDemotedModerator(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_demoted_moderator", String(describing: p1))
  }
  /// %1$@ invited %2$@
  internal static func screenSelectEventInvite(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_invite", String(describing: p1), String(describing: p2))
  }
  /// %1$@ accepted the invite
  internal static func screenSelectEventInviteAccepted(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_invite_accepted", String(describing: p1))
  }
  /// %1$@ declined the invite
  internal static func screenSelectEventInviteDeclined(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_invite_declined", String(describing: p1))
  }
  /// %1$@ invited you to the group
  internal static func screenSelectEventInviteYou(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_invite_you", String(describing: p1))
  }
  /// %1$@ is now in the group
  internal static func screenSelectEventJoin(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_join", String(describing: p1))
  }
  /// You are now in the group
  internal static var screenSelectEventJoinYou: String { return SL10n.tr("Select", "screen_select_event_join_you") }
  /// %1$@ asks to join the group
  internal static func screenSelectEventKnock(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_knock", String(describing: p1))
  }
  /// %1$@ accepted %2$@ to the group
  internal static func screenSelectEventKnockAccepted(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_knock_accepted", String(describing: p1), String(describing: p2))
  }
  /// You accepted %1$@ to the group
  internal static func screenSelectEventKnockAcceptedYou(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_knock_accepted_you", String(describing: p1))
  }
  /// %1$@ declined the request of %2$@
  internal static func screenSelectEventKnockDenied(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_knock_denied", String(describing: p1), String(describing: p2))
  }
  /// %1$@ declined your request to join
  internal static func screenSelectEventKnockDeniedYou(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_knock_denied_you", String(describing: p1))
  }
  /// %1$@ withdrew the request to join
  internal static func screenSelectEventKnockRetracted(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_knock_retracted", String(describing: p1))
  }
  /// %1$@ is no longer in the group
  internal static func screenSelectEventLeave(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_leave", String(describing: p1))
  }
  /// You are no longer in the group
  internal static var screenSelectEventLeaveYou: String { return SL10n.tr("Select", "screen_select_event_leave_you") }
  /// %1$@ is now a moderator of the group
  internal static func screenSelectEventModerator(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_moderator", String(describing: p1))
  }
  /// New name: %1$@
  internal static func screenSelectEventName(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_name", String(describing: p1))
  }
  /// The group name was removed
  internal static var screenSelectEventNameRemoved: String { return SL10n.tr("Select", "screen_select_event_name_removed") }
  /// %1$@ is now %2$@
  internal static func screenSelectEventNameSet(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_name_set", String(describing: p1), String(describing: p2))
  }
  /// %1$@ removed their name
  internal static func screenSelectEventNameUnset(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_name_unset", String(describing: p1))
  }
  /// New name: %1$@
  internal static func screenSelectEventNameYou(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_name_you", String(describing: p1))
  }
  /// %1$@ has a new profile photo
  internal static func screenSelectEventPhoto(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_photo", String(describing: p1))
  }
  /// %1$@ pinned a message
  internal static func screenSelectEventPinned(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_pinned", String(describing: p1))
  }
  /// %1$@ changed the pinned messages
  internal static func screenSelectEventPins(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_pins", String(describing: p1))
  }
  /// %1$@ removed %2$@ from the group
  internal static func screenSelectEventRemove(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_remove", String(describing: p1), String(describing: p2))
  }
  /// %1$@ removed %2$@ from the group: %3$@
  internal static func screenSelectEventRemoveReason(_ p1: Any, _ p2: Any, _ p3: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_remove_reason", String(describing: p1), String(describing: p2), String(describing: p3))
  }
  /// You removed %1$@ from the group
  internal static func screenSelectEventRemoveYou(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_remove_you", String(describing: p1))
  }
  /// You removed %1$@ from the group: %2$@
  internal static func screenSelectEventRemoveYouReason(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_remove_you_reason", String(describing: p1), String(describing: p2))
  }
  /// %1$@ is now %2$@
  internal static func screenSelectEventRenamed(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_renamed", String(describing: p1), String(describing: p2))
  }
  /// New group description: %1$@
  internal static func screenSelectEventTopic(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_topic", String(describing: p1))
  }
  /// The group description was removed
  internal static var screenSelectEventTopicRemoved: String { return SL10n.tr("Select", "screen_select_event_topic_removed") }
  /// The group description was removed
  internal static var screenSelectEventTopicRemovedYou: String { return SL10n.tr("Select", "screen_select_event_topic_removed_you") }
  /// New group description: %1$@
  internal static func screenSelectEventTopicYou(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_topic_you", String(describing: p1))
  }
  /// %1$@ unbanned %2$@
  internal static func screenSelectEventUnban(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_unban", String(describing: p1), String(describing: p2))
  }
  /// %1$@ unpinned a message
  internal static func screenSelectEventUnpinned(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_event_unpinned", String(describing: p1))
  }
  /// Group admin
  internal static var screenSelectGroupAdmin: String { return SL10n.tr("Select", "screen_select_group_admin") }
  /// Description
  internal static var screenSelectGroupDescription: String { return SL10n.tr("Select", "screen_select_group_description") }
  /// Joining…
  internal static var screenSelectGroupJoining: String { return SL10n.tr("Select", "screen_select_group_joining") }
  /// By request
  internal static var screenSelectGroupKindClosed: String { return SL10n.tr("Select", "screen_select_group_kind_closed") }
  /// Closed group
  internal static var screenSelectGroupKindClosedFull: String { return SL10n.tr("Select", "screen_select_group_kind_closed_full") }
  /// Closed
  internal static var screenSelectGroupKindClosedTitle: String { return SL10n.tr("Select", "screen_select_group_kind_closed_title") }
  /// Open
  internal static var screenSelectGroupKindOpen: String { return SL10n.tr("Select", "screen_select_group_kind_open") }
  /// Open group
  internal static var screenSelectGroupKindOpenFull: String { return SL10n.tr("Select", "screen_select_group_kind_open_full") }
  /// You'll stop seeing its messages. You can come back from the catalogue.
  internal static var screenSelectGroupLeaveMessage: String { return SL10n.tr("Select", "screen_select_group_leave_message") }
  /// Leave the group?
  internal static var screenSelectGroupLeaveTitle: String { return SL10n.tr("Select", "screen_select_group_leave_title") }
  /// Comment, optional
  internal static var screenSelectGroupManagementCommentPlaceholder: String { return SL10n.tr("Select", "screen_select_group_management_comment_placeholder") }
  /// %1$@ will see the reason in a notification.
  internal static func screenSelectGroupManagementDeclineMessage(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_group_management_decline_message", String(describing: p1))
  }
  /// Reason, the user will see it
  internal static var screenSelectGroupManagementDeclineReason: String { return SL10n.tr("Select", "screen_select_group_management_decline_reason") }
  /// Wrong city
  internal static var screenSelectGroupManagementDeclineReasonCity: String { return SL10n.tr("Select", "screen_select_group_management_decline_reason_city") }
  /// Another reason
  internal static var screenSelectGroupManagementDeclineReasonOther: String { return SL10n.tr("Select", "screen_select_group_management_decline_reason_other") }
  /// Incomplete profile
  internal static var screenSelectGroupManagementDeclineReasonProfile: String { return SL10n.tr("Select", "screen_select_group_management_decline_reason_profile") }
  /// Decline the request
  internal static var screenSelectGroupManagementDeclineTitle: String { return SL10n.tr("Select", "screen_select_group_management_decline_title") }
  /// That didn't work. Please try again.
  internal static var screenSelectGroupManagementFailed: String { return SL10n.tr("Select", "screen_select_group_management_failed") }
  /// Members
  internal static var screenSelectGroupManagementMembers: String { return SL10n.tr("Select", "screen_select_group_management_members") }
  /// Moderators
  internal static var screenSelectGroupManagementModerators: String { return SL10n.tr("Select", "screen_select_group_management_moderators") }
  /// No new join requests
  internal static var screenSelectGroupManagementNoRequests: String { return SL10n.tr("Select", "screen_select_group_management_no_requests") }
  /// %1$@ will no longer see the group. Coming back is possible in a day at the earliest.
  internal static func screenSelectGroupManagementRemoveMessage(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_group_management_remove_message", String(describing: p1))
  }
  /// Remove the member?
  internal static var screenSelectGroupManagementRemoveTitle: String { return SL10n.tr("Select", "screen_select_group_management_remove_title") }
  /// Request
  internal static var screenSelectGroupManagementRequest: String { return SL10n.tr("Select", "screen_select_group_management_request") }
  /// Join requests
  internal static var screenSelectGroupManagementRequests: String { return SL10n.tr("Select", "screen_select_group_management_requests") }
  /// Join requests · %1$d
  internal static func screenSelectGroupManagementRequestsCount(_ p1: Int) -> String {
    return SL10n.tr("Select", "screen_select_group_management_requests_count", p1)
  }
  /// No new requests
  internal static var screenSelectGroupManagementRequestsEmpty: String { return SL10n.tr("Select", "screen_select_group_management_requests_empty") }
  /// Find a member
  internal static var screenSelectGroupManagementSearch: String { return SL10n.tr("Select", "screen_select_group_management_search") }
  /// Search
  internal static var screenSelectGroupManagementSearchGroups: String { return SL10n.tr("Select", "screen_select_group_management_search_groups") }
  /// Settings
  internal static var screenSelectGroupManagementSettings: String { return SL10n.tr("Select", "screen_select_group_management_settings") }
  /// Plural format key: "%#@count@"
  internal static func screenSelectGroupMembers(_ p1: Int) -> String {
    return SL10n.tr("Select", "screen_select_group_members", p1)
  }
  /// You can ask again after %1$@
  internal static func screenSelectGroupRejoinAfter(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_group_rejoin_after", String(describing: p1))
  }
  /// Request approved
  internal static var screenSelectGroupRequestApproved: String { return SL10n.tr("Select", "screen_select_group_request_approved") }
  /// A few words to the admin (optional)
  internal static var screenSelectGroupRequestMessage: String { return SL10n.tr("Select", "screen_select_group_request_message") }
  /// Request declined
  internal static var screenSelectGroupRequestRejected: String { return SL10n.tr("Select", "screen_select_group_request_rejected") }
  /// Request sent, waiting for the admin
  internal static var screenSelectGroupRequestWaiting: String { return SL10n.tr("Select", "screen_select_group_request_waiting") }
  /// All groups
  internal static var screenSelectGroupRequestsAll: String { return SL10n.tr("Select", "screen_select_group_requests_all") }
  /// People who want to join will show up here
  internal static var screenSelectGroupRequestsEmptyMessage: String { return SL10n.tr("Select", "screen_select_group_requests_empty_message") }
  /// Requests
  internal static var screenSelectGroupRequestsTitle: String { return SL10n.tr("Select", "screen_select_group_requests_title") }
  /// Choose another city or come back later
  internal static var screenSelectGroupsEmptyCityMessage: String { return SL10n.tr("Select", "screen_select_groups_empty_city_message") }
  /// No groups in this city yet
  internal static var screenSelectGroupsEmptyCityTitle: String { return SL10n.tr("Select", "screen_select_groups_empty_city_title") }
  /// When groups appear in your cities, they'll be here.
  internal static var screenSelectGroupsEmptyMessage: String { return SL10n.tr("Select", "screen_select_groups_empty_message") }
  /// No groups yet
  internal static var screenSelectGroupsEmptyTitle: String { return SL10n.tr("Select", "screen_select_groups_empty_title") }
  /// Check your connection and try again.
  internal static var screenSelectGroupsErrorMessage: String { return SL10n.tr("Select", "screen_select_groups_error_message") }
  /// Couldn't refresh. Showing earlier data.
  internal static var screenSelectGroupsErrorRefresh: String { return SL10n.tr("Select", "screen_select_groups_error_refresh") }
  /// Couldn't load
  internal static var screenSelectGroupsErrorTitle: String { return SL10n.tr("Select", "screen_select_groups_error_title") }
  /// Try another word
  internal static var screenSelectGroupsNotFoundMessage: String { return SL10n.tr("Select", "screen_select_groups_not_found_message") }
  /// Nothing found
  internal static var screenSelectGroupsNotFoundTitle: String { return SL10n.tr("Select", "screen_select_groups_not_found_title") }
  /// Search groups
  internal static var screenSelectGroupsSearch: String { return SL10n.tr("Select", "screen_select_groups_search") }
  /// Confirm the sign-in from another of your devices or with your recovery key.
  internal static var screenSelectIdentityConfirmationMessage: String { return SL10n.tr("Select", "screen_select_identity_confirmation_message") }
  /// Use another device
  internal static var screenSelectIdentityConfirmationOtherDevice: String { return SL10n.tr("Select", "screen_select_identity_confirmation_other_device") }
  /// A request will appear in Select
  internal static var screenSelectIdentityConfirmationOtherDeviceSubtitle: String { return SL10n.tr("Select", "screen_select_identity_confirmation_other_device_subtitle") }
  /// Enter recovery key
  internal static var screenSelectIdentityConfirmationRecoveryKey: String { return SL10n.tr("Select", "screen_select_identity_confirmation_recovery_key") }
  /// 12 groups of characters
  internal static var screenSelectIdentityConfirmationRecoveryKeySubtitle: String { return SL10n.tr("Select", "screen_select_identity_confirmation_recovery_key_subtitle") }
  /// No access? Reset the keys
  internal static var screenSelectIdentityConfirmationReset: String { return SL10n.tr("Select", "screen_select_identity_confirmation_reset") }
  /// Confirm this device
  internal static var screenSelectIdentityConfirmationTitle: String { return SL10n.tr("Select", "screen_select_identity_confirmation_title") }
  /// The chat didn't open. Try again or decline the invite.
  internal static var screenSelectJoinFailed: String { return SL10n.tr("Select", "screen_select_join_failed") }
  /// Opening the chat…
  internal static var screenSelectJoinOpening: String { return SL10n.tr("Select", "screen_select_join_opening") }
  /// Country code: %1$@, +%2$@
  internal static func screenSelectLoginCountryA11y(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "screen_select_login_country_a11y", String(describing: p1), String(describing: p2))
  }
  /// Country or code
  internal static var screenSelectLoginCountrySearch: String { return SL10n.tr("Select", "screen_select_login_country_search") }
  /// Country code
  internal static var screenSelectLoginCountryTitle: String { return SL10n.tr("Select", "screen_select_login_country_title") }
  /// Check the phone number
  internal static var screenSelectLoginErrorInvalidNumber: String { return SL10n.tr("Select", "screen_select_login_error_invalid_number") }
  /// This number isn't registered on WhatsApp
  internal static var screenSelectLoginErrorNotOnWhatsapp: String { return SL10n.tr("Select", "screen_select_login_error_not_on_whatsapp") }
  /// Too many attempts. Try again in %1$d min.
  internal static func screenSelectLoginErrorRateLimited(_ p1: Int) -> String {
    return SL10n.tr("Select", "screen_select_login_error_rate_limited", p1)
  }
  /// Private groups in your cities. Enter your phone number to sign in or sign up.
  internal static var screenSelectLoginMessage: String { return SL10n.tr("Select", "screen_select_login_message") }
  /// Phone number
  internal static var screenSelectLoginPhoneLabel: String { return SL10n.tr("Select", "screen_select_login_phone_label") }
  /// By continuing you agree to the [terms of service](%1$@)
  internal static func screenSelectLoginTerms(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_login_terms", String(describing: p1))
  }
  /// Select
  internal static var screenSelectLoginTitle: String { return SL10n.tr("Select", "screen_select_login_title") }
  /// We'll send a code to WhatsApp
  internal static var screenSelectLoginWhatsappHint: String { return SL10n.tr("Select", "screen_select_login_whatsapp_hint") }
  /// This is your only device. Only the recovery key will open your old messages.
  internal static var screenSelectLogoutHasKeyMessage: String { return SL10n.tr("Select", "screen_select_logout_has_key_message") }
  /// Without it a new phone won’t have your old messages.
  internal static var screenSelectLogoutNoKeyMessage: String { return SL10n.tr("Select", "screen_select_logout_no_key_message") }
  /// Save the key first
  internal static var screenSelectLogoutNoKeyTitle: String { return SL10n.tr("Select", "screen_select_logout_no_key_title") }
  /// Your messages aren’t saved yet. We’ll go on once you’re online.
  internal static var screenSelectLogoutOfflineMessage: String { return SL10n.tr("Select", "screen_select_logout_offline_message") }
  /// No connection to the server
  internal static var screenSelectLogoutOfflineTitle: String { return SL10n.tr("Select", "screen_select_logout_offline_title") }
  /// Your messages stay on your other device.
  internal static var screenSelectLogoutOtherDeviceMessage: String { return SL10n.tr("Select", "screen_select_logout_other_device_message") }
  /// If you sign out now, some of your old messages won’t open on a new phone.
  internal static var screenSelectLogoutSavingMessage: String { return SL10n.tr("Select", "screen_select_logout_saving_message") }
  /// Saving your messages
  internal static var screenSelectLogoutSavingTitle: String { return SL10n.tr("Select", "screen_select_logout_saving_title") }
  /// Sign out?
  internal static var screenSelectLogoutTitle: String { return SL10n.tr("Select", "screen_select_logout_title") }
  /// Audit log
  internal static var screenSelectManagementAuditLog: String { return SL10n.tr("Select", "screen_select_management_audit_log") }
  /// Log
  internal static var screenSelectManagementAuditLogTitle: String { return SL10n.tr("Select", "screen_select_management_audit_log_title") }
  /// Blocked
  internal static var screenSelectManagementBlocked: String { return SL10n.tr("Select", "screen_select_management_blocked") }
  /// Cities
  internal static var screenSelectManagementCities: String { return SL10n.tr("Select", "screen_select_management_cities") }
  /// City code
  internal static var screenSelectManagementCityCode: String { return SL10n.tr("Select", "screen_select_management_city_code") }
  /// Edit city
  internal static var screenSelectManagementCityEdit: String { return SL10n.tr("Select", "screen_select_management_city_edit") }
  /// Hidden from the catalogue
  internal static var screenSelectManagementCityHidden: String { return SL10n.tr("Select", "screen_select_management_city_hidden") }
  /// The city is hidden. Its groups don't show in the catalogue.
  internal static var screenSelectManagementCityHiddenFootnote: String { return SL10n.tr("Select", "screen_select_management_city_hidden_footnote") }
  /// City name
  internal static var screenSelectManagementCityName: String { return SL10n.tr("Select", "screen_select_management_city_name") }
  /// New city
  internal static var screenSelectManagementCityNew: String { return SL10n.tr("Select", "screen_select_management_city_new") }
  /// There is already a city with the code “%1$@”. Enter another one.
  internal static func screenSelectManagementCityTaken(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_management_city_taken", String(describing: p1))
  }
  /// Show in the catalogue
  internal static var screenSelectManagementCityVisible: String { return SL10n.tr("Select", "screen_select_management_city_visible") }
  /// Reported by: %1$@
  internal static func screenSelectManagementComplaintFrom(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_management_complaint_from", String(describing: p1))
  }
  /// Reported by: %1$@ · %2$@
  internal static func screenSelectManagementComplaintFromGroup(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "screen_select_management_complaint_from_group", String(describing: p1), String(describing: p2))
  }
  /// Didn't load completely
  internal static var screenSelectManagementComplaintIncomplete: String { return SL10n.tr("Select", "screen_select_management_complaint_incomplete") }
  /// Resolved
  internal static var screenSelectManagementComplaintResolved: String { return SL10n.tr("Select", "screen_select_management_complaint_resolved") }
  /// Complaints
  internal static var screenSelectManagementComplaints: String { return SL10n.tr("Select", "screen_select_management_complaints") }
  /// New complaints show here.
  internal static var screenSelectManagementComplaintsEmptyMessage: String { return SL10n.tr("Select", "screen_select_management_complaints_empty_message") }
  /// No complaints
  internal static var screenSelectManagementComplaintsEmptyTitle: String { return SL10n.tr("Select", "screen_select_management_complaints_empty_title") }
  /// The user never sees who complained.
  internal static var screenSelectManagementComplaintsFootnote: String { return SL10n.tr("Select", "screen_select_management_complaints_footnote") }
  /// %1$@, now “%2$@”
  internal static func screenSelectManagementCurrentRole(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "screen_select_management_current_role", String(describing: p1), String(describing: p2))
  }
  /// Total groups
  internal static var screenSelectManagementGroups: String { return SL10n.tr("Select", "screen_select_management_groups") }
  /// Contact matches per day
  internal static var screenSelectManagementLimitContacts: String { return SL10n.tr("Select", "screen_select_management_limit_contacts") }
  /// Wrong codes before a block
  internal static var screenSelectManagementLimitOtpAttempts: String { return SL10n.tr("Select", "screen_select_management_limit_otp_attempts") }
  /// Codes per number per hour
  internal static var screenSelectManagementLimitOtpPerHour: String { return SL10n.tr("Select", "screen_select_management_limit_otp_per_hour") }
  /// Code resend, seconds
  internal static var screenSelectManagementLimitOtpResend: String { return SL10n.tr("Select", "screen_select_management_limit_otp_resend") }
  /// Limits
  internal static var screenSelectManagementLimits: String { return SL10n.tr("Select", "screen_select_management_limits") }
  /// Latest actions
  internal static var screenSelectManagementRecent: String { return SL10n.tr("Select", "screen_select_management_recent") }
  /// Breaking the group's rules
  internal static var screenSelectManagementRemoveReason: String { return SL10n.tr("Select", "screen_select_management_remove_reason") }
  /// Admins
  internal static var screenSelectManagementRoleAdmins: String { return SL10n.tr("Select", "screen_select_management_role_admins") }
  /// All
  internal static var screenSelectManagementRoleAll: String { return SL10n.tr("Select", "screen_select_management_role_all") }
  /// Managers
  internal static var screenSelectManagementRoleManagers: String { return SL10n.tr("Select", "screen_select_management_role_managers") }
  /// Models
  internal static var screenSelectManagementRoleModels: String { return SL10n.tr("Select", "screen_select_management_role_models") }
  /// Role
  internal static var screenSelectManagementRoleTitle: String { return SL10n.tr("Select", "screen_select_management_role_title") }
  /// Platform settings
  internal static var screenSelectManagementSettings: String { return SL10n.tr("Select", "screen_select_management_settings") }
  /// User
  internal static var screenSelectManagementUser: String { return SL10n.tr("Select", "screen_select_management_user") }
  /// Block reason
  internal static var screenSelectManagementUserBlockReason: String { return SL10n.tr("Select", "screen_select_management_user_block_reason") }
  /// City
  internal static var screenSelectManagementUserCity: String { return SL10n.tr("Select", "screen_select_management_user_city") }
  /// Platform role
  internal static var screenSelectManagementUserRole: String { return SL10n.tr("Select", "screen_select_management_user_role") }
  /// Users and roles
  internal static var screenSelectManagementUsers: String { return SL10n.tr("Select", "screen_select_management_users") }
  /// Change the search or the filter.
  internal static var screenSelectManagementUsersNotFoundMessage: String { return SL10n.tr("Select", "screen_select_management_users_not_found_message") }
  /// Nick or phone
  internal static var screenSelectManagementUsersSearch: String { return SL10n.tr("Select", "screen_select_management_users_search") }
  /// Create the first group for your city
  internal static var screenSelectMyGroupsEmptyMessage: String { return SL10n.tr("Select", "screen_select_my_groups_empty_message") }
  /// You have no groups yet
  internal static var screenSelectMyGroupsEmptyTitle: String { return SL10n.tr("Select", "screen_select_my_groups_empty_title") }
  /// Join requests: %1$d
  internal static func screenSelectMyGroupsRequests(_ p1: Int) -> String {
    return SL10n.tr("Select", "screen_select_my_groups_requests", p1)
  }
  /// Your requests to closed groups show here.
  internal static var screenSelectMyRequestsEmptyMessage: String { return SL10n.tr("Select", "screen_select_my_requests_empty_message") }
  /// No requests
  internal static var screenSelectMyRequestsEmptyTitle: String { return SL10n.tr("Select", "screen_select_my_requests_empty_title") }
  /// Answered
  internal static var screenSelectMyRequestsResolvedSection: String { return SL10n.tr("Select", "screen_select_my_requests_resolved_section") }
  /// You are in
  internal static var screenSelectMyRequestsStatusJoined: String { return SL10n.tr("Select", "screen_select_my_requests_status_joined") }
  /// Declined. %1$@
  internal static func screenSelectMyRequestsStatusRejectedReason(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_my_requests_status_rejected_reason", String(describing: p1))
  }
  /// Declined, again after %1$@
  internal static func screenSelectMyRequestsStatusRejectedUntil(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_my_requests_status_rejected_until", String(describing: p1))
  }
  /// Again after %1$@
  internal static func screenSelectMyRequestsStatusRetryAfter(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_my_requests_status_retry_after", String(describing: p1))
  }
  /// Waiting
  internal static var screenSelectMyRequestsStatusWaiting: String { return SL10n.tr("Select", "screen_select_my_requests_status_waiting") }
  /// Withdrawn
  internal static var screenSelectMyRequestsStatusWithdrawn: String { return SL10n.tr("Select", "screen_select_my_requests_status_withdrawn") }
  /// My requests
  internal static var screenSelectMyRequestsTitle: String { return SL10n.tr("Select", "screen_select_my_requests_title") }
  /// Waiting for an answer
  internal static var screenSelectMyRequestsWaitingSection: String { return SL10n.tr("Select", "screen_select_my_requests_waiting_section") }
  /// Select shows which of your contacts are already here. Numbers aren't stored without your consent.
  internal static var screenSelectNewChatAccessMessage: String { return SL10n.tr("Select", "screen_select_new_chat_access_message") }
  /// Find people you know
  internal static var screenSelectNewChatAccessTitle: String { return SL10n.tr("Select", "screen_select_new_chat_access_title") }
  /// No access to contacts. Turn it on in iPhone Settings.
  internal static var screenSelectNewChatContactsDenied: String { return SL10n.tr("Select", "screen_select_new_chat_contacts_denied") }
  /// Found by nick
  internal static var screenSelectNewChatFoundByNick: String { return SL10n.tr("Select", "screen_select_new_chat_found_by_nick") }
  /// I'm on Select — private groups of our city. Join me!
  internal static var screenSelectNewChatInviteText: String { return SL10n.tr("Select", "screen_select_new_chat_invite_text") }
  /// No contacts yet
  internal static var screenSelectNewChatNoContacts: String { return SL10n.tr("Select", "screen_select_new_chat_no_contacts") }
  /// Not on Select
  internal static var screenSelectNewChatNotOnSelect: String { return SL10n.tr("Select", "screen_select_new_chat_not_on_select") }
  /// Nothing found
  internal static var screenSelectNewChatNothingFound: String { return SL10n.tr("Select", "screen_select_new_chat_nothing_found") }
  /// Check the nick: the search finds exact matches only
  internal static var screenSelectNewChatNothingFoundMessage: String { return SL10n.tr("Select", "screen_select_new_chat_nothing_found_message") }
  /// Already on Select
  internal static var screenSelectNewChatOnSelect: String { return SL10n.tr("Select", "screen_select_new_chat_on_select") }
  /// This user limits messages
  internal static var screenSelectNewChatRestricted: String { return SL10n.tr("Select", "screen_select_new_chat_restricted") }
  /// Exact nick
  internal static var screenSelectNewChatSearch: String { return SL10n.tr("Select", "screen_select_new_chat_search") }
  /// Syncing contacts…
  internal static var screenSelectNewChatSyncing: String { return SL10n.tr("Select", "screen_select_new_chat_syncing") }
  /// Notifications on this device
  internal static var screenSelectNotificationSettingsDevice: String { return SL10n.tr("Select", "screen_select_notification_settings_device") }
  /// Turn on to choose what to notify you about.
  internal static var screenSelectNotificationSettingsDeviceOffFootnote: String { return SL10n.tr("Select", "screen_select_notification_settings_device_off_footnote") }
  /// Direct chats
  internal static var screenSelectNotificationSettingsDirect: String { return SL10n.tr("Select", "screen_select_notification_settings_direct") }
  /// Groups
  internal static var screenSelectNotificationSettingsGroups: String { return SL10n.tr("Select", "screen_select_notification_settings_groups") }
  /// Invitations to groups and chats
  internal static var screenSelectNotificationSettingsInvites: String { return SL10n.tr("Select", "screen_select_notification_settings_invites") }
  /// Mentions of the whole group
  internal static var screenSelectNotificationSettingsMentions: String { return SL10n.tr("Select", "screen_select_notification_settings_mentions") }
  /// Messages
  internal static var screenSelectNotificationSettingsMessages: String { return SL10n.tr("Select", "screen_select_notification_settings_messages") }
  /// Chats turned off only notify you of mentions.
  internal static var screenSelectNotificationSettingsMessagesFootnote: String { return SL10n.tr("Select", "screen_select_notification_settings_messages_footnote") }
  /// Sound
  internal static var screenSelectNotificationSettingsSound: String { return SL10n.tr("Select", "screen_select_notification_settings_sound") }
  /// Default
  internal static var screenSelectNotificationSettingsSoundDefault: String { return SL10n.tr("Select", "screen_select_notification_settings_sound_default") }
  /// Soft
  internal static var screenSelectNotificationSettingsSoundFade: String { return SL10n.tr("Select", "screen_select_notification_settings_sound_fade") }
  /// Notifications are off in the iPhone settings
  internal static var screenSelectNotificationSettingsSystemOff: String { return SL10n.tr("Select", "screen_select_notification_settings_system_off") }
  /// Join requests
  internal static var screenSelectNotificationsJoinRequests: String { return SL10n.tr("Select", "screen_select_notifications_join_requests") }
  /// Messages arrive right away, even when the app is closed.
  internal static var screenSelectNotificationsMessage: String { return SL10n.tr("Select", "screen_select_notifications_message") }
  /// New messages
  internal static var screenSelectNotificationsNewMessages: String { return SL10n.tr("Select", "screen_select_notifications_new_messages") }
  /// Replies in direct chats
  internal static var screenSelectNotificationsReplies: String { return SL10n.tr("Select", "screen_select_notifications_replies") }
  /// Turn on notifications
  internal static var screenSelectNotificationsTitle: String { return SL10n.tr("Select", "screen_select_notifications_title") }
  /// Code from WhatsApp
  internal static var screenSelectOtpCodeA11y: String { return SL10n.tr("Select", "screen_select_otp_code_a11y") }
  /// The code has expired. Request a new one.
  internal static var screenSelectOtpErrorCodeExpired: String { return SL10n.tr("Select", "screen_select_otp_error_code_expired") }
  /// Wrong code. Check the WhatsApp message.
  internal static var screenSelectOtpErrorInvalidCode: String { return SL10n.tr("Select", "screen_select_otp_error_invalid_code") }
  /// Couldn't sign in. Try again.
  internal static var screenSelectOtpErrorSignInFailed: String { return SL10n.tr("Select", "screen_select_otp_error_sign_in_failed") }
  /// The code was sent to WhatsApp on %1$@
  internal static func screenSelectOtpMessage(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_otp_message", String(describing: p1))
  }
  /// New code in %1$@
  internal static func screenSelectOtpResendIn(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_otp_resend_in", String(describing: p1))
  }
  /// Enter the code
  internal static var screenSelectOtpTitle: String { return SL10n.tr("Select", "screen_select_otp_title") }
  /// Add a photo
  internal static var screenSelectProfileAddPhoto: String { return SL10n.tr("Select", "screen_select_profile_add_photo") }
  /// Date of birth
  internal static var screenSelectProfileBirthDate: String { return SL10n.tr("Select", "screen_select_profile_birth_date") }
  /// You’ll stop seeing this person’s messages in direct chats and groups.
  internal static var screenSelectProfileBlockMessage: String { return SL10n.tr("Select", "screen_select_profile_block_message") }
  /// Block: %1$@?
  internal static func screenSelectProfileBlockTitle(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_profile_block_title", String(describing: p1))
  }
  /// You blocked this person
  internal static var screenSelectProfileBlockedBanner: String { return SL10n.tr("Select", "screen_select_profile_blocked_banner") }
  /// Change the photo
  internal static var screenSelectProfileChangePhoto: String { return SL10n.tr("Select", "screen_select_profile_change_photo") }
  /// City
  internal static var screenSelectProfileCity: String { return SL10n.tr("Select", "screen_select_profile_city") }
  /// Profile
  internal static var screenSelectProfileEditTitle: String { return SL10n.tr("Select", "screen_select_profile_edit_title") }
  /// 3 to 32 characters: Latin letters, digits, “_” and “.”
  internal static var screenSelectProfileErrorNickInvalid: String { return SL10n.tr("Select", "screen_select_profile_error_nick_invalid") }
  /// This nick is taken
  internal static var screenSelectProfileErrorNickTaken: String { return SL10n.tr("Select", "screen_select_profile_error_nick_taken") }
  /// You can sign up from 18
  internal static var screenSelectProfileErrorUnderage: String { return SL10n.tr("Select", "screen_select_profile_error_underage") }
  /// Couldn’t load the profile.
  internal static var screenSelectProfileLoadFailed: String { return SL10n.tr("Select", "screen_select_profile_load_failed") }
  /// This is how people in groups will see you.
  internal static var screenSelectProfileMessage: String { return SL10n.tr("Select", "screen_select_profile_message") }
  /// %1$@ limits who can message them
  internal static func screenSelectProfileMessagesRestricted(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_profile_messages_restricted", String(describing: p1))
  }
  /// Name
  internal static var screenSelectProfileName: String { return SL10n.tr("Select", "screen_select_profile_name") }
  /// First and last name
  internal static var screenSelectProfileNamePlaceholder: String { return SL10n.tr("Select", "screen_select_profile_name_placeholder") }
  /// Nick
  internal static var screenSelectProfileNick: String { return SL10n.tr("Select", "screen_select_profile_nick") }
  /// I agree to the processing of my data and to showing my number to others
  internal static var screenSelectProfilePersonalDataConsent: String { return SL10n.tr("Select", "screen_select_profile_personal_data_consent") }
  /// Phone
  internal static var screenSelectProfilePhone: String { return SL10n.tr("Select", "screen_select_profile_phone") }
  /// Everyone sees your phone number in your profile. Contact support to change it.
  internal static var screenSelectProfilePhoneFootnote: String { return SL10n.tr("Select", "screen_select_profile_phone_footnote") }
  /// Profile photo
  internal static var screenSelectProfilePhotoA11y: String { return SL10n.tr("Select", "screen_select_profile_photo_a11y") }
  /// Couldn’t save the profile. Try again.
  internal static var screenSelectProfileSaveFailed: String { return SL10n.tr("Select", "screen_select_profile_save_failed") }
  /// I'm 18 or older and accept the [terms](%1$@)
  internal static func screenSelectProfileTermsConsent(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_profile_terms_consent", String(describing: p1))
  }
  /// Your profile
  internal static var screenSelectProfileTitle: String { return SL10n.tr("Select", "screen_select_profile_title") }
  /// Save the changes?
  internal static var screenSelectProfileUnsavedTitle: String { return SL10n.tr("Select", "screen_select_profile_unsaved_title") }
  /// Delete account
  internal static var screenSelectReauthDeleteAccountTitle: String { return SL10n.tr("Select", "screen_select_reauth_delete_account_title") }
  /// Your profile and number will be deleted, the people you wrote to keep the messages.
  internal static var screenSelectReauthDeleteAccountWarning: String { return SL10n.tr("Select", "screen_select_reauth_delete_account_warning") }
  /// The code was sent to WhatsApp on %1$@.
  internal static func screenSelectReauthMessage(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_reauth_message", String(describing: p1))
  }
  /// Reset keys
  internal static var screenSelectReauthResetKeysTitle: String { return SL10n.tr("Select", "screen_select_reauth_reset_keys_title") }
  /// Your old messages will become unavailable.
  internal static var screenSelectReauthResetKeysWarning: String { return SL10n.tr("Select", "screen_select_reauth_reset_keys_warning") }
  /// your number
  internal static var screenSelectReauthYourNumber: String { return SL10n.tr("Select", "screen_select_reauth_your_number") }
  /// The key isn't confirmed on this device. Without it your message history stays locked.
  internal static var screenSelectRecoveryGateConfirmMessage: String { return SL10n.tr("Select", "screen_select_recovery_gate_confirm_message") }
  /// Confirm your recovery key
  internal static var screenSelectRecoveryGateConfirmTitle: String { return SL10n.tr("Select", "screen_select_recovery_gate_confirm_title") }
  /// Create a key
  internal static var screenSelectRecoveryGateCreateKey: String { return SL10n.tr("Select", "screen_select_recovery_gate_create_key") }
  /// Enter the key
  internal static var screenSelectRecoveryGateEnterKey: String { return SL10n.tr("Select", "screen_select_recovery_gate_enter_key") }
  /// Reset with a WhatsApp code
  internal static var screenSelectRecoveryGateReset: String { return SL10n.tr("Select", "screen_select_recovery_gate_reset") }
  /// Without the key your messages won't come back on a new phone. This step is required.
  internal static var screenSelectRecoveryGateSetUpMessage: String { return SL10n.tr("Select", "screen_select_recovery_gate_set_up_message") }
  /// Save your recovery key
  internal static var screenSelectRecoveryGateSetUpTitle: String { return SL10n.tr("Select", "screen_select_recovery_gate_set_up_title") }
  /// Use it to confirm a new device and get your encrypted chats back.
  internal static var screenSelectRecoveryKeyActiveMessage: String { return SL10n.tr("Select", "screen_select_recovery_key_active_message") }
  /// Your new recovery key is active
  internal static var screenSelectRecoveryKeyChangedTitle: String { return SL10n.tr("Select", "screen_select_recovery_key_changed_title") }
  /// Your recovery key is active
  internal static var screenSelectRecoveryKeyCheckedTitle: String { return SL10n.tr("Select", "screen_select_recovery_key_checked_title") }
  /// Continue signing out
  internal static var screenSelectRecoveryKeyContinueSignOut: String { return SL10n.tr("Select", "screen_select_recovery_key_continue_sign_out") }
  /// Recovery key copied
  internal static var screenSelectRecoveryKeyCopied: String { return SL10n.tr("Select", "screen_select_recovery_key_copied") }
  /// 12 groups of 4 characters. Enter them in order or paste the whole key.
  internal static var screenSelectRecoveryKeyEnterMessage: String { return SL10n.tr("Select", "screen_select_recovery_key_enter_message") }
  /// Enter your recovery key
  internal static var screenSelectRecoveryKeyEnterTitle: String { return SL10n.tr("Select", "screen_select_recovery_key_enter_title") }
  /// This key doesn't match. Check it and try again.
  internal static var screenSelectRecoveryKeyInvalid: String { return SL10n.tr("Select", "screen_select_recovery_key_invalid") }
  /// Write down the 12 groups of characters and keep them safe.
  internal static var screenSelectRecoveryKeySaveMessage: String { return SL10n.tr("Select", "screen_select_recovery_key_save_message") }
  /// Recovery key
  internal static var screenSelectRecoveryKeyTitle: String { return SL10n.tr("Select", "screen_select_recovery_key_title") }
  /// No one from Select will ask for your key. Don't send it in a chat.
  internal static var screenSelectRecoveryKeyWarning: String { return SL10n.tr("Select", "screen_select_recovery_key_warning") }
  /// Album
  internal static var screenSelectReplyAlbum: String { return SL10n.tr("Select", "screen_select_reply_album") }
  /// Loading the message
  internal static var screenSelectReplyLoading: String { return SL10n.tr("Select", "screen_select_reply_loading") }
  /// Location
  internal static var screenSelectReplyLocation: String { return SL10n.tr("Select", "screen_select_reply_location") }
  /// Photo
  internal static var screenSelectReplyPhoto: String { return SL10n.tr("Select", "screen_select_reply_photo") }
  /// Video
  internal static var screenSelectReplyVideo: String { return SL10n.tr("Select", "screen_select_reply_video") }
  /// Voice message
  internal static var screenSelectReplyVoice: String { return SL10n.tr("Select", "screen_select_reply_voice") }
  /// What happened?
  internal static var screenSelectReportComment: String { return SL10n.tr("Select", "screen_select_report_comment") }
  /// The report goes to the platform moderators. The user won’t know who sent it.
  internal static var screenSelectReportMessage: String { return SL10n.tr("Select", "screen_select_report_message") }
  /// The report goes to the platform moderators. %1$@ won’t know who sent it.
  internal static func screenSelectReportMessageName(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_report_message_name", String(describing: p1))
  }
  /// This message and up to 10 before it are attached
  internal static var screenSelectReportNoticeMessage: String { return SL10n.tr("Select", "screen_select_report_notice_message") }
  /// The user’s profile is attached
  internal static var screenSelectReportNoticeProfile: String { return SL10n.tr("Select", "screen_select_report_notice_profile") }
  /// Abuse
  internal static var screenSelectReportReasonAbuse: String { return SL10n.tr("Select", "screen_select_report_reason_abuse") }
  /// Fraud
  internal static var screenSelectReportReasonFraud: String { return SL10n.tr("Select", "screen_select_report_reason_fraud") }
  /// May be under 18
  internal static var screenSelectReportReasonMinor: String { return SL10n.tr("Select", "screen_select_report_reason_minor") }
  /// Other
  internal static var screenSelectReportReasonOther: String { return SL10n.tr("Select", "screen_select_report_reason_other") }
  /// Spam
  internal static var screenSelectReportReasonSpam: String { return SL10n.tr("Select", "screen_select_report_reason_spam") }
  /// Report
  internal static var screenSelectReportTitle: String { return SL10n.tr("Select", "screen_select_report_title") }
  /// Other people will see that your keys have changed
  internal static var screenSelectResetContacts: String { return SL10n.tr("Select", "screen_select_reset_contacts") }
  /// You’ll have to confirm your other devices again
  internal static var screenSelectResetDevices: String { return SL10n.tr("Select", "screen_select_reset_devices") }
  /// Your account, contacts, settings and chat list will stay
  internal static var screenSelectResetKept: String { return SL10n.tr("Select", "screen_select_reset_kept") }
  /// You’ll lose the old messages that are stored only on the server
  internal static var screenSelectResetLost: String { return SL10n.tr("Select", "screen_select_reset_lost") }
  /// Only reset the keys if you can’t use your other device and have lost the key.
  internal static var screenSelectResetMessage: String { return SL10n.tr("Select", "screen_select_reset_message") }
  /// It looks like you have no encrypted chats yet. You can safely reset the keys.
  internal static var screenSelectResetNoChats: String { return SL10n.tr("Select", "screen_select_reset_no_chats") }
  /// You have no other confirmed device and no recovery key. To go on using Select, reset the keys.
  internal static var screenSelectResetNoOptionsMessage: String { return SL10n.tr("Select", "screen_select_reset_no_options_message") }
  /// You need to reset the keys
  internal static var screenSelectResetNoOptionsTitle: String { return SL10n.tr("Select", "screen_select_reset_no_options_title") }
  /// Reset the keys?
  internal static var screenSelectResetTitle: String { return SL10n.tr("Select", "screen_select_reset_title") }
  /// You create groups, approve requests and appoint moderators.
  internal static var screenSelectRoleAdminSummary: String { return SL10n.tr("Select", "screen_select_role_admin_summary") }
  /// You offer meetings in groups and talk in private.
  internal static var screenSelectRoleManagerSummary: String { return SL10n.tr("Select", "screen_select_role_manager_summary") }
  /// Your role decides what you see in the app.
  internal static var screenSelectRoleMessage: String { return SL10n.tr("Select", "screen_select_role_message") }
  /// You join groups and answer meeting offers.
  internal static var screenSelectRoleModelSummary: String { return SL10n.tr("Select", "screen_select_role_model_summary") }
  /// Who are you?
  internal static var screenSelectRoleTitle: String { return SL10n.tr("Select", "screen_select_role_title") }
  /// You blocked this person
  internal static var screenSelectRoomCantWriteBlocked: String { return SL10n.tr("Select", "screen_select_room_cant_write_blocked") }
  /// You can't write in this chat
  internal static var screenSelectRoomCantWriteDirect: String { return SL10n.tr("Select", "screen_select_room_cant_write_direct") }
  /// Only admins can write in this group
  internal static var screenSelectRoomCantWriteGroup: String { return SL10n.tr("Select", "screen_select_room_cant_write_group") }
  /// Write the first message
  internal static var screenSelectRoomFirstMessage: String { return SL10n.tr("Select", "screen_select_room_first_message") }
  /// %1$@: encryption keys changed
  internal static func screenSelectRoomKeysChanged(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_room_keys_changed", String(describing: p1))
  }
  /// Plural format key: "%#@count@"
  internal static func screenSelectRoomKnockRequests(_ p1: Int) -> String {
    return SL10n.tr("Select", "screen_select_room_knock_requests", p1)
  }
  /// Call in progress · %1$@
  internal static func screenSelectRoomOngoingCallMembers(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_room_ongoing_call_members", String(describing: p1))
  }
  /// Call in progress
  internal static var screenSelectRoomOngoingCallTitle: String { return SL10n.tr("Select", "screen_select_room_ongoing_call_title") }
  /// New members see messages from the moment they join
  internal static var screenSelectRoomOpenGroupNotice: String { return SL10n.tr("Select", "screen_select_room_open_group_notice") }
  /// %1$@: encryption keys changed after verification
  internal static func screenSelectRoomVerifiedKeysChanged(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_room_verified_keys_changed", String(describing: p1))
  }
  /// Encryption
  internal static var screenSelectSecurityEncryption: String { return SL10n.tr("Select", "screen_select_security_encryption") }
  /// You need the key to open your old messages on a new phone.
  internal static var screenSelectSecurityRecoveryKeyFootnote: String { return SL10n.tr("Select", "screen_select_security_recovery_key_footnote") }
  /// Not confirmed
  internal static var screenSelectSecurityRecoveryKeyNotConfirmed: String { return SL10n.tr("Select", "screen_select_security_recovery_key_not_confirmed") }
  /// Not created
  internal static var screenSelectSecurityRecoveryKeyNotSet: String { return SL10n.tr("Select", "screen_select_security_recovery_key_not_set") }
  /// Saved
  internal static var screenSelectSecurityRecoveryKeySaved: String { return SL10n.tr("Select", "screen_select_security_recovery_key_saved") }
  /// Security
  internal static var screenSelectSecurityTitle: String { return SL10n.tr("Select", "screen_select_security_title") }
  /// About
  internal static var screenSelectSettingsAbout: String { return SL10n.tr("Select", "screen_select_settings_about") }
  /// Blocked users
  internal static var screenSelectSettingsBlocked: String { return SL10n.tr("Select", "screen_select_settings_blocked") }
  /// Who can message me directly
  internal static var screenSelectSettingsDmPolicy: String { return SL10n.tr("Select", "screen_select_settings_dm_policy") }
  /// Edit profile
  internal static var screenSelectSettingsEditProfile: String { return SL10n.tr("Select", "screen_select_settings_edit_profile") }
  /// Notifications
  internal static var screenSelectSettingsNotifications: String { return SL10n.tr("Select", "screen_select_settings_notifications") }
  /// Privacy
  internal static var screenSelectSettingsPrivacy: String { return SL10n.tr("Select", "screen_select_settings_privacy") }
  /// Security
  internal static var screenSelectSettingsSecurity: String { return SL10n.tr("Select", "screen_select_settings_security") }
  /// Key
  internal static var screenSelectSettingsSecurityDetails: String { return SL10n.tr("Select", "screen_select_settings_security_details") }
  /// Sign in again with your phone number. If you can't, you'll see why.
  internal static var screenSelectSignedOutMessage: String { return SL10n.tr("Select", "screen_select_signed_out_message") }
  /// Session ended
  internal static var screenSelectSignedOutTitle: String { return SL10n.tr("Select", "screen_select_signed_out_title") }
  /// Chats
  internal static var screenSelectTabChats: String { return SL10n.tr("Select", "screen_select_tab_chats") }
  /// Groups
  internal static var screenSelectTabGroups: String { return SL10n.tr("Select", "screen_select_tab_groups") }
  /// Management
  internal static var screenSelectTabManagement: String { return SL10n.tr("Select", "screen_select_tab_management") }
  /// My groups
  internal static var screenSelectTabMyGroups: String { return SL10n.tr("Select", "screen_select_tab_my_groups") }
  /// Settings
  internal static var screenSelectTabSettings: String { return SL10n.tr("Select", "screen_select_tab_settings") }
  /// The call ended
  internal static var screenSelectTimelineCallEnded: String { return SL10n.tr("Select", "screen_select_timeline_call_ended") }
  /// The call started
  internal static var screenSelectTimelineCallStarted: String { return SL10n.tr("Select", "screen_select_timeline_call_started") }
  /// Call · %1$@
  internal static func screenSelectTimelineCallStartedMembers(_ p1: Any) -> String {
    return SL10n.tr("Select", "screen_select_timeline_call_started_members", String(describing: p1))
  }
  /// Message deleted
  internal static var screenSelectTimelineDeleted: String { return SL10n.tr("Select", "screen_select_timeline_deleted") }
  /// Messages are encrypted and can't be deleted
  internal static var screenSelectTimelineEncryptionNotice: String { return SL10n.tr("Select", "screen_select_timeline_encryption_notice") }
  /// Hide events
  internal static var screenSelectTimelineHideEvents: String { return SL10n.tr("Select", "screen_select_timeline_hide_events") }
  /// New messages
  internal static var screenSelectTimelineNewMessages: String { return SL10n.tr("Select", "screen_select_timeline_new_messages") }
  /// No access to the message
  internal static var screenSelectTimelineNoAccess: String { return SL10n.tr("Select", "screen_select_timeline_no_access") }
  /// Not sent · Details
  internal static var screenSelectTimelineNotSent: String { return SL10n.tr("Select", "screen_select_timeline_not_sent") }
  /// Read by %1$d
  internal static func screenSelectTimelineReadBy(_ p1: Int) -> String {
    return SL10n.tr("Select", "screen_select_timeline_read_by", p1)
  }
  /// Show events: %1$d
  internal static func screenSelectTimelineShowEvents(_ p1: Int) -> String {
    return SL10n.tr("Select", "screen_select_timeline_show_events", p1)
  }
  /// Couldn't decrypt the message
  internal static var screenSelectTimelineUndecryptable: String { return SL10n.tr("Select", "screen_select_timeline_undecryptable") }
  /// This kind of message isn't supported yet
  internal static var screenSelectTimelineUnsupported: String { return SL10n.tr("Select", "screen_select_timeline_unsupported") }
  /// %1$@ of %2$@
  internal static func screenSelectTimelineVoiceProgress(_ p1: Any, _ p2: Any) -> String {
    return SL10n.tr("Select", "screen_select_timeline_voice_progress", String(describing: p1), String(describing: p2))
  }
  /// Waiting for the key…
  internal static var screenSelectTimelineWaitingForKey: String { return SL10n.tr("Select", "screen_select_timeline_waiting_for_key") }
  /// Add a caption
  internal static var screenSelectUploadCaption: String { return SL10n.tr("Select", "screen_select_upload_caption") }
  /// Caption
  internal static var screenSelectUploadCaptionShort: String { return SL10n.tr("Select", "screen_select_upload_caption_short") }
  /// %1$d of %2$d
  internal static func screenSelectUploadPosition(_ p1: Int, _ p2: Int) -> String {
    return SL10n.tr("Select", "screen_select_upload_position", p1, p2)
  }
  /// The other device must show the same ones in the same order.
  internal static var screenSelectVerificationCompareMessage: String { return SL10n.tr("Select", "screen_select_verification_compare_message") }
  /// Compare the emojis
  internal static var screenSelectVerificationCompareTitle: String { return SL10n.tr("Select", "screen_select_verification_compare_title") }
  /// Time ran out, the request was declined or something went wrong.
  internal static var screenSelectVerificationFailedMessage: String { return SL10n.tr("Select", "screen_select_verification_failed_message") }
  /// Verification failed
  internal static var screenSelectVerificationFailedTitle: String { return SL10n.tr("Select", "screen_select_verification_failed_title") }
  /// That device must already be confirmed.
  internal static var screenSelectVerificationStartMessage: String { return SL10n.tr("Select", "screen_select_verification_start_message") }
  /// Open Select on another device
  internal static var screenSelectVerificationStartTitle: String { return SL10n.tr("Select", "screen_select_verification_start_title") }
  /// You can read and send messages securely.
  internal static var screenSelectVerificationVerifiedMessage: String { return SL10n.tr("Select", "screen_select_verification_verified_message") }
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
