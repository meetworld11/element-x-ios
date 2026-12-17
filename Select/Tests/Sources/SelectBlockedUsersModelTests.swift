//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Combine
@testable import ElementX
import Testing

struct SelectBlockedUsersModelTests {
    let ignoredUsersSubject = CurrentValueSubject<[String]?, Never>(["@denis:select.test", "@vitaly:select.test"])
    let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test"))
    let blockedUsers: SelectBlockedUsersModel
    
    init() {
        clientProxy.ignoredUsersPublisher = ignoredUsersSubject.asCurrentValuePublisher()
        clientProxy.profileForClosure = { .success(UserProfile(userID: $0, displayName: $0 == "@denis:select.test" ? "Денис Орлов" : nil)) }
        blockedUsers = SelectBlockedUsersModel(blockedUsers: SelectBlockedUsers(clientProxy: clientProxy), userProfiles: SelectUserProfiles(clientProxy: clientProxy))
    }
    
    @Test("The blocked people show with their names, without one with the ID")
    func names() async {
        #expect(blockedUsers.userIDs == ["@denis:select.test", "@vitaly:select.test"])
        #expect(blockedUsers.name(of: "@denis:select.test") == "@denis:select.test")
        
        await blockedUsers.loadProfiles()
        
        #expect(blockedUsers.name(of: "@denis:select.test") == "Денис Орлов")
        #expect(blockedUsers.name(of: "@vitaly:select.test") == "@vitaly:select.test")
    }
    
    @Test("An unblocked person leaves the list with the sync")
    func unblock() async throws {
        clientProxy.unignoreUserClosure = { [ignoredUsersSubject] userID in
            ignoredUsersSubject.value?.removeAll { $0 == userID }
            return .success(())
        }
        
        let deferred = deferFulfillment(blockedUsers.observe(\.userIDs)) { $0 == ["@vitaly:select.test"] }
        await blockedUsers.unblock("@denis:select.test")
        try await deferred.fulfill()
        
        #expect(blockedUsers.unblockingUserID == nil)
        #expect(!blockedUsers.hasFailed)
    }
    
    @Test("A refused unblocking keeps the person and says so")
    func failure() async {
        clientProxy.unignoreUserReturnValue = .failure(.forbiddenAccess)
        
        await blockedUsers.unblock("@denis:select.test")
        
        #expect(blockedUsers.userIDs == ["@denis:select.test", "@vitaly:select.test"])
        #expect(blockedUsers.hasFailed)
        blockedUsers.dismissFailure()
        #expect(!blockedUsers.hasFailed)
    }
}
