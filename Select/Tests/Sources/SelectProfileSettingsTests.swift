//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Foundation
import Testing

struct SelectProfileSettingsTests {
    // MARK: - Complaints (AC-C11)
    
    @Test("A message complaint carries the message and at most 10 before it, never state events")
    func reportMessages() {
        let items = (0..<14).map { index in textItem(index) } + [stateItem()]
        
        let messages = SelectReportModel.messages(reporting: "$12", in: items)
        
        #expect(messages.map(\.eventID) == (2...12).map { "$\($0)" })
        #expect(messages.last?.body == "Сообщение 12")
    }
    
    @Test("A profile complaint has no messages; a message complaint names its room and event")
    func reportRequest() throws {
        let apiClient = SelectAPIClientMock(.existingUser)
        let profile = SelectReportModel(target: .init(targetUserID: "@bob:select.test"), apiClient: apiClient)
        profile.reason = .spam
        #expect(try #require(profile.request).messages == nil)
        
        let message = SelectReportModel(target: .init(targetUserID: "@bob:select.test", roomID: "!room", eventID: "$1",
                                                      messages: [.init(eventID: "$1", senderID: "@bob:select.test", sentAt: .now, body: "Привет")]),
                                        apiClient: apiClient)
        #expect(message.request == nil, "No reason, no complaint")
        message.reason = .minor
        message.comment = "  "
        let request = try #require(message.request)
        #expect(request.eventID == "$1")
        #expect(request.messages?.count == 1)
        #expect(request.comment == nil)
        #expect(request.reason == "minor")
    }
    
    @Test("A complaint goes to the backend; a refused one says so", arguments: [true, false])
    func reportSend(isAccepted: Bool) async {
        let apiClient = SelectAPIClientMock(.existingUser)
        if !isAccepted {
            apiClient.createComplaintAttachmentsReturnValue = .failure(.network)
        }
        let model = SelectReportModel(target: .init(targetUserID: "@bob:select.test"), apiClient: apiClient)
        await model.send()
        #expect(apiClient.createComplaintAttachmentsCallsCount == 0, "No reason, nothing sent")
        model.reason = .fraud
        
        await model.send()
        
        #expect(model.state == (isAccepted ? .sent : .failed))
        #expect(apiClient.createComplaintAttachmentsReceivedArguments?.complaint.reason == "fraud")
        #expect(SelectReportModel.Reason.allCases.allSatisfy { !$0.title.isEmpty })
    }
    
    @Test("A refused policy keeps the old one")
    func dmPolicyFailure() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = makeDMPolicyModel(apiClient: apiClient)
        await model.load()
        let saved = model.policy
        apiClient.setDMPolicyReturnValue = .failure(.network)
        
        #expect(saved != nil && saved != .sharedGroups)
        await model.select(.sharedGroups).value
        
        #expect(model.policy == saved)
        #expect(model.hasFailed)
        model.dismissFailure()
        #expect(!model.hasFailed)
    }
    
    // MARK: - Who can message me (AC-C21)
    
    @Test("Choosing a policy saves it; «Только контакты» matches the address book at once")
    func dmPolicy() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.setDMPolicyClosure = { .success($0) }
        let model = makeDMPolicyModel(apiClient: apiClient)
        
        await model.select(.sharedGroups).value
        #expect(apiClient.setDMPolicyReceivedPolicy == .sharedGroups)
        #expect(apiClient.matchContactsPepperVersionHashesCallsCount == 0)
        
        await model.select(.contacts).value
        #expect(model.policy == .contacts)
        #expect(apiClient.matchContactsPepperVersionHashesCallsCount == 1)
    }
    
    @Test("Of the choices made during a request only the last one is sent, and the older answer doesn't replace it")
    func dmPolicyQuickChoices() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = makeDMPolicyModel(apiClient: apiClient)
        var sent: [SelectDMPolicy] = []
        apiClient.setDMPolicyClosure = { [model] policy in
            sent.append(policy)
            #expect(model.policy == policy)
            if policy == .sharedGroups {
                model.select(.contacts)
                model.select(.everyone)
            }
            return .success(policy)
        }
        
        await model.select(.sharedGroups).value
        
        #expect(sent == [.sharedGroups, .everyone])
        #expect(model.policy == .everyone)
        #expect(!model.hasFailed)
    }
    
    @Test("A refused later choice goes back to the one saved before it")
    func dmPolicyQuickChoiceFailure() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = makeDMPolicyModel(apiClient: apiClient)
        apiClient.setDMPolicyClosure = { [model] policy in
            guard policy == .sharedGroups else { return .failure(.network) }
            model.select(.everyone)
            return .success(policy)
        }
        
        await model.select(.sharedGroups).value
        
        #expect(model.policy == .sharedGroups)
        #expect(model.hasFailed)
    }
    
    @Test("A policy asked for before a choice doesn't replace it when it comes later")
    func dmPolicyLateLoad() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.setDMPolicyClosure = { .success($0) }
        let model = makeDMPolicyModel(apiClient: apiClient)
        apiClient.dmPolicyClosure = { [model] in
            await model.select(.sharedGroups).value
            return .success(.everyone)
        }
        
        await model.load()
        
        #expect(model.policy == .sharedGroups)
    }
    
    @Test("Loading cancelled with its screen isn't a failure", arguments: [true, false])
    func dmPolicyLoadFailure(isCancelled: Bool) async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.dmPolicyReturnValue = .failure(.network)
        let model = makeDMPolicyModel(apiClient: apiClient)
        
        let loading = Task { await model.load() }
        if isCancelled {
            loading.cancel()
        }
        await loading.value
        
        #expect(apiClient.dmPolicyCallsCount == 1)
        #expect(model.hasFailed == !isCancelled)
    }
    
    @Test("At session start «Только контакты» is matched again only after 7 days", arguments: [(days: 8.0, matches: 1), (days: 2.0, matches: 0)])
    func dmPolicyRefresh(days: Double, matches: Int) async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.dmPolicyReturnValue = .success(.contacts)
        let defaults = UserDefaults(suiteName: "SelectProfileSettingsTests") ?? .standard
        defaults.removePersistentDomain(forName: "SelectProfileSettingsTests")
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        defaults.set(now.addingTimeInterval(-days * 24 * 3600), forKey: "lastMatch.@alice:select.test")
        let model = SelectDMPolicyModel(apiClient: apiClient, contactsStore: SelectFixedContactsStore(access: .authorized),
                                        userID: "@alice:select.test", userDefaults: defaults, now: { now })
        
        await model.refreshIfNeeded()
        
        #expect(apiClient.matchContactsPepperVersionHashesCallsCount == matches)
    }
    
    // MARK: - Deleting the account (AC-C20)
    
    @Test("DELETE /me goes only with the code from the reauthentication")
    func deleteAccount() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectDeleteAccountModel(apiClient: apiClient)
        
        #expect(await model.delete(reauthCode: "") == false)
        #expect(apiClient.deleteMeReauthCodeCallsCount == 0)
        
        #expect(await model.delete(reauthCode: "reauth-123"))
        #expect(apiClient.deleteMeReauthCodeReceivedReauthCode == "reauth-123")
    }
    
    @Test("A refused deletion keeps the session and says so")
    func deleteAccountFailure() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.deleteMeReauthCodeReturnValue = .failure(.network)
        let model = SelectDeleteAccountModel(apiClient: apiClient)
        
        #expect(await model.delete(reauthCode: "reauth-123") == false)
        #expect(model.hasFailed)
        #expect(!model.isDeleting)
    }
    
    @Test("Closing the sheet doesn't cancel a deletion that has started")
    func deleteAccountCancelled() async {
        let apiClient = SelectAPIClientMock(.existingUser)
        let model = SelectDeleteAccountModel(apiClient: apiClient)
        var deletion: Task<Bool, Never>?
        apiClient.deleteMeReauthCodeClosure = { [model] _ in
            #expect(model.isDeleting)
            deletion?.cancel()
            return Task.isCancelled ? .failure(.network) : .success(())
        }
        #expect(!model.isDeleting)
        
        deletion = Task { await model.delete(reauthCode: "reauth-123") }
        
        #expect(await deletion?.value == true)
        #expect(!model.hasFailed)
    }
    
    // MARK: - Helpers
    
    private func makeDMPolicyModel(apiClient: SelectAPIClientMock) -> SelectDMPolicyModel {
        let defaults = UserDefaults(suiteName: "SelectProfileSettingsTests.policy") ?? .standard
        defaults.removePersistentDomain(forName: "SelectProfileSettingsTests.policy")
        return SelectDMPolicyModel(apiClient: apiClient, contactsStore: SelectFixedContactsStore(access: .authorized),
                                   userID: "@alice:select.test", userDefaults: defaults)
    }
    
    private func textItem(_ index: Int) -> RoomTimelineItemViewState {
        let item = TextRoomTimelineItem(id: .event(uniqueID: .init("\(index)"), eventOrTransactionID: .eventID("$\(index)")),
                                        timestamp: .init(timeIntervalSince1970: TimeInterval(index)),
                                        isOutgoing: false, isEditable: false, canBeRepliedTo: true,
                                        sender: .init(id: "@bob:select.test"),
                                        content: .init(body: "Сообщение \(index)"))
        return RoomTimelineItemViewState(item: item, groupStyle: .single)
    }
    
    private func stateItem() -> RoomTimelineItemViewState {
        let item = StateRoomTimelineItem(id: .event(uniqueID: .init("state"), eventOrTransactionID: .eventID("$state")),
                                         body: "Боб вошёл", timestamp: .now, isOutgoing: false, isEditable: false, canBeRepliedTo: false,
                                         sender: .init(id: "@bob:select.test"))
        return RoomTimelineItemViewState(item: item, groupStyle: .single)
    }
}
