//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectUserProfilesTests {
    let clientProxy = ClientProxyMock(.init(userID: "@alice:select.test"))
    let userProfiles: SelectUserProfiles
    
    init() {
        clientProxy.profileForClosure = { .success(UserProfile(userID: $0, displayName: "Имя \($0)", avatarURL: .mockMXCUserAvatar)) }
        userProfiles = SelectUserProfiles(clientProxy: clientProxy)
    }
    
    @Test("Every person of a list gets a name and a photo, also past the limit of parallel requests")
    func list() async {
        let userIDs = (0...SelectUserProfiles.batchLimit).map { "@\($0):select.test" }
        #expect(userProfiles.name(of: userIDs[0]) == nil)
        
        await userProfiles.load(userIDs)
        
        #expect(userIDs.allSatisfy { userProfiles.name(of: $0) == "Имя \($0)" })
        #expect(userProfiles.avatarURL(of: userIDs[0]) == .mockMXCUserAvatar)
        #expect(clientProxy.profileForCallsCount == userIDs.count)
    }
    
    @Test("A person is asked for once: twice in a list, at the same time and later")
    func repeatedRequests() async {
        async let first: Void = userProfiles.load(["@olga:select.test", "@olga:select.test"])
        async let second: Void = userProfiles.load(["@olga:select.test"])
        _ = await (first, second)
        await userProfiles.load(["@olga:select.test"])
        
        #expect(clientProxy.profileForCallsCount == 1)
        #expect(userProfiles.name(of: "@olga:select.test") == "Имя @olga:select.test")
    }
    
    @Test("Without a name there is none to show; a failure is asked again, an empty name isn't")
    func missingNames() async {
        clientProxy.profileForClosure = { $0 == "@blank:select.test" ? .success(UserProfile(userID: $0, displayName: " ")) : .failure(.forbiddenAccess) }
        
        await userProfiles.load(["@blank:select.test", "@gone:select.test"])
        #expect(userProfiles.name(of: "@blank:select.test") == nil)
        #expect(userProfiles.name(of: "@gone:select.test") == nil)
        
        clientProxy.profileForClosure = { .success(UserProfile(userID: $0, displayName: "Ольга Соколова")) }
        await userProfiles.load(["@blank:select.test", "@gone:select.test"])
        #expect(userProfiles.name(of: "@blank:select.test") == nil)
        #expect(userProfiles.name(of: "@gone:select.test") == "Ольга Соколова")
    }
}
