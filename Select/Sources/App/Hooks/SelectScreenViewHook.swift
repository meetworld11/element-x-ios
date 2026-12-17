//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Replaces upstream screen views with Select ones, keyed by the upstream view type.
struct SelectScreenViewHook: ScreenViewHookProtocol {
    typealias Replacement = @MainActor (_ original: any View) -> AnyView
    
    /// Replacement factories by `ObjectIdentifier` of the upstream view type.
    let replacements: [ObjectIdentifier: Replacement]
    
    init(runtime: SelectRuntime, links: SelectLinks, contactsStore: SelectContactsStoreProtocol, pendingContactsAccess: SelectPendingContactsAccess) {
        let deletedAccount = SelectDeletedAccount()
        replacements = Dictionary(uniqueKeysWithValues: [
            Self.replacement(of: HomeScreen.self) { original in
                SelectHomeScreen(context: original.context,
                                 runtime: runtime,
                                 listModel: SelectChatListModel(userID: runtime.sessionContext?.userID ?? "",
                                                                notificationSettings: runtime.sessionContext?.notificationSettings),
                                 cities: runtime.sessionContext.map { SelectCitiesModel(apiClient: $0.apiClient, userID: $0.userID) },
                                 contactsAccess: runtime.sessionContext.map {
                                     SelectContactsAccessModel(userID: $0.userID, apiClient: $0.apiClient, contactsStore: contactsStore,
                                                               pendingContactsAccess: pendingContactsAccess)
                                 })
            },
            Self.replacement(of: RemoteLogoutScreen.self) { original in
                SelectRemoteLogoutScreen(context: original.context, termsURL: links.terms)
            },
            Self.replacement(of: IdentityConfirmationScreen.self) { original in
                SelectIdentityConfirmationScreen(context: original.context)
            },
            Self.replacement(of: SessionVerificationScreen.self) { original in
                SelectSessionVerificationScreen(context: original.context)
            },
            Self.replacement(of: NotificationPermissionsScreen.self) { original in
                SelectNotificationPermissionsScreen(context: original.context)
            },
            Self.replacement(of: SecureBackupScreen.self) { original in
                SelectSecureBackupScreen(context: original.context)
            },
            Self.replacement(of: RoomScreen.self) { original in
                Self.roomScreen(replacing: original, runtime: runtime)
            },
            Self.replacement(of: JoinRoomScreen.self) { original in
                SelectJoinRoomScreen(context: original.context,
                                     original: original,
                                     autoAction: SelectJoinRoomAutoAction(userID: runtime.sessionContext?.userID ?? ""),
                                     runtime: runtime)
            },
            Self.replacement(of: RoomDetailsScreen.self) { original in
                // Members see the group's info, its admin runs it.
                if original.context.viewState.isDirect {
                    AnyView(SelectRoomDetailsScreen(context: original.context, runtime: runtime))
                } else if original.context.viewState.canEditBaseInfo {
                    AnyView(SelectGroupManagementLoader(original: original, runtime: runtime))
                } else {
                    Self.groupInfoScreen(context: original.context, runtime: runtime)
                }
            },
            Self.replacement(of: RoomMemberDetailsScreen.self) { original in
                SelectRoomMemberProfile(context: original.context, runtime: runtime)
            },
            Self.replacement(of: UserProfileScreen.self) { original in
                SelectProfileView(userID: original.context.viewState.userID,
                                  name: original.context.viewState.userProfile?.displayName ?? original.context.viewState.userID,
                                  avatarURL: original.context.viewState.userProfile?.avatarURL,
                                  mediaProvider: original.context.mediaProvider,
                                  isOwnProfile: original.context.viewState.isOwnUser,
                                  isBlocked: nil,
                                  runtime: runtime)
            },
            Self.replacement(of: SettingsScreen.self) { original in
                SelectSettingsScreen(context: original.context, runtime: runtime, termsURL: links.terms, deletedAccount: deletedAccount)
            },
            Self.replacement(of: ModerationAndSafetySettingsScreen.self) { original in
                Self.privacyScreen(replacing: original, runtime: runtime, contactsStore: contactsStore)
            },
            Self.replacement(of: NotificationSettingsScreen.self) { original in
                Self.notificationSettingsScreen(replacing: original, runtime: runtime)
            },
            Self.replacement(of: UserDetailsEditScreen.self) { original in
                Self.userDetailsEditScreen(replacing: original, runtime: runtime)
            },
            Self.replacement(of: SecureBackupLogoutConfirmationScreen.self) { original in
                SelectLogoutScreen(context: original.context, deletedAccount: deletedAccount)
            },
            Self.replacement(of: MediaUploadPreviewScreen.self) { original in
                SelectMediaUploadPreviewScreen(context: original.context)
            },
            Self.replacement(of: StartChatScreen.self) { original in
                Self.startChatScreen(replacing: original, runtime: runtime, contactsStore: contactsStore)
            },
            Self.replacement(of: EncryptionResetScreen.self) { original in
                SelectEncryptionResetScreen(context: original.context)
            },
            Self.replacement(of: EncryptionResetPasswordScreen.self) { original in
                if let session = runtime.sessionContext {
                    AnyView(SelectEncryptionResetPasswordScreen(context: original.context,
                                                                reauthViewModel: .init(purpose: .resetKeys, apiClient: session.apiClient, userID: session.userID)))
                } else {
                    AnyView(original)
                }
            }
        ])
    }
    
    @MainActor private static func startChatScreen(replacing original: StartChatScreen,
                                                   runtime: SelectRuntime,
                                                   contactsStore: SelectContactsStoreProtocol) -> AnyView {
        guard let session = runtime.sessionContext else { return AnyView(original) }
        return AnyView(SelectStartChatScreen(context: original.context,
                                             model: SelectStartChatModel(apiClient: session.apiClient,
                                                                         contactsStore: contactsStore,
                                                                         defaultCountry: .current,
                                                                         userProfiles: session.userProfiles)))
    }
    
    @MainActor private static func groupInfoScreen(context: RoomDetailsScreenViewModel.Context, runtime: SelectRuntime) -> AnyView {
        let group = runtime.knownGroups[context.viewState.details.id]
        return AnyView(SelectGroupInfoScreen(context: context, runtime: runtime, group: group, cityName: group.flatMap { runtime.cityNames[$0.cityID] }))
    }
    
    /// The Select room screen on the upstream view models, read from the upstream view.
    @MainActor static func roomScreen(replacing original: RoomScreen, runtime: SelectRuntime) -> AnyView {
        guard let context = SelectMirror.observedObject("context", of: original, as: RoomScreenViewModelType.Context.self),
              let timelineContext = SelectMirror.observedObject("timelineContext", of: original, as: TimelineViewModelType.Context.self) else {
            MXLog.error("RoomScreen's view models moved, showing the upstream room screen.")
            return AnyView(original)
        }
        return AnyView(SelectRoomScreen(context: context,
                                        timelineContext: timelineContext,
                                        composerContext: original.composerToolbar.context,
                                        runtime: runtime,
                                        blockedUsers: runtime.sessionContext?.blockedUsers))
    }
    
    @MainActor private static func privacyScreen(replacing original: ModerationAndSafetySettingsScreen, runtime: SelectRuntime, contactsStore: SelectContactsStoreProtocol) -> AnyView {
        guard let session = runtime.sessionContext else { return AnyView(original) }
        return AnyView(SelectPrivacyScreen(context: original.context,
                                           policyModel: SelectDMPolicyModel(apiClient: session.apiClient, contactsStore: contactsStore, userID: session.userID),
                                           blockedUsers: session.blockedUsers.map { SelectBlockedUsersModel(blockedUsers: $0, userProfiles: session.userProfiles) },
                                           mediaProvider: session.mediaProvider))
    }
    
    @MainActor private static func notificationSettingsScreen(replacing original: NotificationSettingsScreen, runtime: SelectRuntime) -> AnyView {
        guard let notificationSettings = runtime.sessionContext?.notificationSettings else { return AnyView(original) }
        return AnyView(SelectNotificationSettingsScreen(context: original.context,
                                                        model: SelectDefaultNotificationsModel(notificationSettings: notificationSettings)))
    }
    
    @MainActor private static func userDetailsEditScreen(replacing original: UserDetailsEditScreen, runtime: SelectRuntime) -> AnyView {
        guard let session = runtime.sessionContext else { return AnyView(original) }
        return AnyView(SelectUserDetailsEditScreen(context: original.context,
                                                   model: SelectProfileEditModel(apiClient: session.apiClient, userID: session.userID)))
    }
    
    /// A typed replacement factory for the upstream view `Original`.
    private static func replacement<Original: View>(of type: Original.Type,
                                                    _ makeView: @escaping @MainActor (Original) -> some View) -> (ObjectIdentifier, Replacement) {
        (ObjectIdentifier(type), { original in
            guard let original = original as? Original else {
                fatalError("\(Swift.type(of: original)) isn't \(Original.self)")
            }
            return AnyView(makeView(original))
        })
    }
    
    func view(for original: any View) -> AnyView? {
        replacements[ObjectIdentifier(type(of: original))]?(original)
    }
}
