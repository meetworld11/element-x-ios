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
                SelectModelOwner {
                    (list: SelectChatListModel(userID: runtime.sessionContext?.userID ?? "",
                                               notificationSettings: runtime.sessionContext?.notificationSettings),
                     cities: runtime.sessionContext.map { SelectCitiesModel(apiClient: $0.apiClient, userID: $0.userID) },
                     contactsAccess: runtime.sessionContext.map {
                         SelectContactsAccessModel(userID: $0.userID, apiClient: $0.apiClient, contactsStore: contactsStore,
                                                   pendingContactsAccess: pendingContactsAccess)
                     })
                } content: { models in
                    SelectHomeScreen(context: original.context,
                                     runtime: runtime,
                                     listModel: models.list,
                                     cities: models.cities,
                                     contactsAccess: models.contactsAccess)
                }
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
                Self.joinRoomScreen(replacing: original, runtime: runtime)
            },
            Self.replacement(of: RoomDetailsScreen.self) { original in
                SelectRoomDetailsSwitch(original: original, runtime: runtime)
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
                SelectModelOwner {
                    SelectMediaUploadPreviewModel(urls: original.context.viewState.mediaURLs)
                } content: { model in
                    SelectMediaUploadPreviewScreen(context: original.context, model: model)
                }
            },
            Self.replacement(of: StartChatScreen.self) { original in
                Self.startChatScreen(replacing: original, runtime: runtime, contactsStore: contactsStore)
            },
            Self.replacement(of: EncryptionResetScreen.self) { original in
                SelectEncryptionResetScreen(context: original.context)
            },
            Self.replacement(of: EncryptionResetPasswordScreen.self) { original in
                if let session = runtime.sessionContext {
                    AnyView(SelectModelOwner {
                        SelectReauthCodeScreenViewModel(purpose: .resetKeys, apiClient: session.apiClient, userID: session.userID)
                    } content: { reauthViewModel in
                        SelectEncryptionResetPasswordScreen(context: original.context, reauthViewModel: reauthViewModel)
                    })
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
        return AnyView(SelectModelOwner {
            SelectStartChatModel(apiClient: session.apiClient,
                                 contactsStore: contactsStore,
                                 defaultCountry: .current,
                                 userProfiles: session.userProfiles)
        } content: { model in
            SelectStartChatScreen(context: original.context, model: model)
        })
    }
    
    /// The Select room screen on the upstream view models, read from the upstream view.
    @MainActor static func roomScreen(replacing original: RoomScreen, runtime: SelectRuntime) -> AnyView {
        guard let context = SelectMirror.observedObject("context", of: original, as: RoomScreenViewModelType.Context.self),
              let timelineContext = SelectMirror.observedObject("timelineContext", of: original, as: TimelineViewModelType.Context.self) else {
            MXLog.error("RoomScreen's view models moved, showing the upstream room screen.")
            return AnyView(original)
        }
        return AnyView(SelectModelOwner {
            SelectRoomModel(roomID: timelineContext.viewState.roomID, runtime: runtime, blockedUsers: runtime.sessionContext?.blockedUsers)
        } content: { model in
            SelectRoomScreen(context: context,
                             timelineContext: timelineContext,
                             composerContext: original.composerToolbar.context,
                             runtime: runtime,
                             model: model)
        })
    }
    
    @MainActor private static func joinRoomScreen(replacing original: JoinRoomScreen, runtime: SelectRuntime) -> AnyView {
        AnyView(SelectModelOwner {
            SelectJoinRoomModel(context: original.context,
                                autoAction: SelectJoinRoomAutoAction(userID: runtime.sessionContext?.userID ?? ""),
                                runtime: runtime)
        } content: { model in
            SelectJoinRoomScreen(context: original.context, original: original, runtime: runtime, model: model)
        })
    }
    
    @MainActor private static func privacyScreen(replacing original: ModerationAndSafetySettingsScreen, runtime: SelectRuntime, contactsStore: SelectContactsStoreProtocol) -> AnyView {
        guard let session = runtime.sessionContext else { return AnyView(original) }
        return AnyView(SelectModelOwner {
            (policy: SelectDMPolicyModel(apiClient: session.apiClient, contactsStore: contactsStore, userID: session.userID),
             blockedUsers: session.blockedUsers.map { SelectBlockedUsersModel(blockedUsers: $0, userProfiles: session.userProfiles) })
        } content: { models in
            SelectPrivacyScreen(context: original.context,
                                policyModel: models.policy,
                                blockedUsers: models.blockedUsers,
                                mediaProvider: session.mediaProvider)
        })
    }
    
    @MainActor private static func notificationSettingsScreen(replacing original: NotificationSettingsScreen, runtime: SelectRuntime) -> AnyView {
        guard let notificationSettings = runtime.sessionContext?.notificationSettings else { return AnyView(original) }
        return AnyView(SelectModelOwner {
            SelectDefaultNotificationsModel(notificationSettings: notificationSettings)
        } content: { model in
            SelectNotificationSettingsScreen(context: original.context, model: model)
        })
    }
    
    @MainActor private static func userDetailsEditScreen(replacing original: UserDetailsEditScreen, runtime: SelectRuntime) -> AnyView {
        guard let session = runtime.sessionContext else { return AnyView(original) }
        return AnyView(SelectModelOwner {
            SelectProfileEditModel(apiClient: session.apiClient, userID: session.userID)
        } content: { model in
            SelectUserDetailsEditScreen(context: original.context, model: model)
        })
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

/// Makes the models of a screen once, when it first shows: the navigation asks for the screen again on each of its updates.
struct SelectModelOwner<Models, Content: View>: View {
    private let makeModels: () -> Models
    private let content: (Models) -> Content
    // A box, as the models can't be made before the first `body`: every update of the navigation makes this view again.
    @State private var storage = SelectModelStorage<Models>()
    
    init(makeModels: @escaping () -> Models, @ViewBuilder content: @escaping (Models) -> Content) {
        self.makeModels = makeModels
        self.content = content
    }
    
    var body: some View {
        content(storage.models(or: makeModels))
    }
}

private final class SelectModelStorage<Models> {
    private var models: Models?
    
    func models(or makeModels: () -> Models) -> Models {
        if let models {
            return models
        }
        let models = makeModels()
        self.models = models
        return models
    }
}

/// The details of a direct chat, or of a group: members see its info, its admin runs it.
struct SelectRoomDetailsSwitch: View {
    let original: RoomDetailsScreen
    let runtime: SelectRuntime
    /// By the rights at the opening: rights that change later don't replace the open screen, with its sheets.
    @State private var isManaging: Bool
    
    init(original: RoomDetailsScreen, runtime: SelectRuntime) {
        self.original = original
        self.runtime = runtime
        _isManaging = State(initialValue: original.context.viewState.canEditBaseInfo)
    }
    
    var body: some View {
        if original.context.viewState.isDirect {
            SelectRoomDetailsScreen(context: original.context, runtime: runtime)
        } else if isManaging {
            SelectGroupManagementLoader(original: original, runtime: runtime)
        } else {
            let group = runtime.knownGroups[original.context.viewState.details.id]
            SelectGroupInfoScreen(context: original.context, runtime: runtime, group: group, cityName: group.flatMap { runtime.cityNames[$0.cityID] })
        }
    }
}
