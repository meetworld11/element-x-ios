//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectJoinRoomAutoActionTests {
    nonisolated static let bot = "@select:select.test"
    let autoAction = SelectJoinRoomAutoAction(userID: "@alice:select.test")
    
    @Test("The bot is @select on the user's server")
    func botUserID() {
        #expect(autoAction.botUserID == Self.bot)
    }
    
    @Test("An invite to a direct chat is accepted at once")
    func directChat() {
        #expect(autoAction.action(for: .invited(isDM: true), roomCreator: nil, inviter: "@anna:select.test", myStatus: nil, elapsed: 0).isAcceptInvite)
    }
    
    @Test("A group invite in a bot room waits 10 s for the server, then joins",
          arguments: [(inviter: bot, myStatus: SelectMyGroupStatus?.none), (inviter: "@olga:select.test", myStatus: .knocked)])
    func botGroup(inviter: String, myStatus: SelectMyGroupStatus?) {
        #expect(autoAction.action(for: .invited(isDM: false), roomCreator: Self.bot, inviter: inviter, myStatus: myStatus, elapsed: 9) == nil)
        #expect(autoAction.action(for: .invited(isDM: false), roomCreator: Self.bot, inviter: inviter, myStatus: myStatus, elapsed: 10).isAcceptInvite)
    }
    
    @Test("Other group invites and every other mode stay with the user")
    func manual() {
        // A moderator's invite without a request.
        #expect(autoAction.action(for: .invited(isDM: false), roomCreator: Self.bot, inviter: "@olga:select.test", myStatus: nil, elapsed: 60) == nil)
        // «Модерация Select» as the name of someone else's ID is not the bot.
        #expect(autoAction.action(for: .invited(isDM: false), roomCreator: "@impostor:select.test", inviter: "@impostor:select.test", myStatus: nil, elapsed: 60) == nil)
        for mode in [JoinRoomScreenMode.loading, .joinable, .knockable] {
            #expect(autoAction.action(for: mode, roomCreator: Self.bot, inviter: Self.bot, myStatus: .knocked, elapsed: 60) == nil)
        }
    }
    
    @Test("The chat has no name until it's known: upstream's title says that there is no preview")
    func name() {
        func name(_ details: JoinRoomScreenRoomDetails?, _ mode: JoinRoomScreenMode) -> String? {
            SelectJoinRoomScreen.name(in: .init(roomID: "!dm:select.test", roomDetails: details, mode: mode))
        }
        let inviter = RoomInviterDetails(member: RoomMemberProxyMock.mockDan)
        
        #expect(name(nil, .invited(isDM: true)) == nil)
        // The details come before the mode.
        #expect(name(details(inviter: inviter), .loading) == nil)
        #expect(name(details(inviter: inviter), .invited(isDM: true)) == inviter.displayName)
        // Once the user is in, or when the inviter isn't known.
        #expect(name(details(), .invited(isDM: true)) == nil)
        #expect(name(details(name: "Ужины в центре"), .invited(isDM: false)) == "Ужины в центре")
    }
    
    private func details(name: String? = nil, inviter: RoomInviterDetails? = nil) -> JoinRoomScreenRoomDetails {
        JoinRoomScreenRoomDetails(name: name, topic: nil, canonicalAlias: nil, avatar: nil, memberCount: nil, heroes: [], inviter: inviter,
                                  isDirect: true, isSpace: false, childrenCount: nil, spaceVisibility: nil)
    }
}

private extension Optional where Wrapped == JoinRoomScreenViewAction {
    var isAcceptInvite: Bool {
        switch self {
        case .acceptInvite: true
        default: false
        }
    }
}
