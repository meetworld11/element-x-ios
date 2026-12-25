//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import Testing

struct SelectJoinRoomModelTests {
    private let upstream = JoinRoomViewModelSpy(mode: .invited(isDM: true))
    private let runtime = SelectRuntime()
    
    @Test("A join that leaves the screen on the invite for too long fails, and trying again waits anew")
    func failureAndRetry() async {
        let model = makeModel()
        #expect(!model.hasFailed)
        
        await model.joinAutomatically()
        #expect(upstream.actions == ["acceptInvite"])
        #expect(model.hasFailed)
        
        model.retry()
        #expect(!model.hasFailed)
        #expect(model.retryCount == 1)
        #expect(upstream.actions == ["acceptInvite", "acceptInvite"])
        
        // The screen runs it for the new `retryCount`.
        await model.joinAutomatically()
        #expect(upstream.actions == ["acceptInvite", "acceptInvite"], "Trying again has sent the action already")
        #expect(model.hasFailed)
    }
    
    @Test("Leaving before the timeout isn't a failure; back on the screen the wait starts again, without a second join")
    func returnToScreen() async {
        let model = makeModel()
        let firstVisit = Task { await model.joinAutomatically() }
        upstream.onAction = { firstVisit.cancel() }
        await firstVisit.value
        #expect(!model.hasFailed)
        
        await model.joinAutomatically()
        
        #expect(model.hasFailed)
        #expect(upstream.actions == ["acceptInvite"])
    }
    
    @Test("A join that worked isn't a failure")
    func success() async {
        let model = makeModel()
        upstream.onAction = { [upstream] in upstream.state.mode = .joinable }
        
        await model.joinAutomatically()
        
        #expect(upstream.actions == ["acceptInvite"])
        #expect(!model.hasFailed)
    }
    
    @Test("«Вступить» on the catalogue card joins its group once")
    func pendingJoin() async {
        upstream.state.mode = .joinable
        let model = makeModel()
        runtime.pendingJoinRoomID = "!other:select.test"
        await model.joinAutomatically()
        #expect(upstream.actions.isEmpty)
        
        runtime.pendingJoinRoomID = upstream.state.roomID
        await model.joinAutomatically()
        await model.joinAutomatically()
        
        #expect(upstream.actions == ["join"])
        #expect(runtime.pendingJoinRoomID == nil)
        #expect(!model.hasFailed)
    }
    
    @Test("A group invite waits for the user until its group is found")
    func groupInvite() async {
        upstream.state.mode = .invited(isDM: false)
        let model = makeModel()
        #expect(!model.isAutomatic)
        
        await model.joinAutomatically()
        #expect(upstream.actions.isEmpty)
        
        let summary = SelectGroupSummary(groupID: "g", roomID: "!room:select.test", kind: .closed, name: "Ужины", cityID: "moscow", memberCount: 4, myStatus: .invited)
        model.group = SelectGroupPreviewModel(summary: summary, apiClient: SelectAPIClientMock(.existingUser))
        #expect(model.isAutomatic)
    }
    
    // MARK: - Helpers
    
    private func makeModel(joinTimeout: Duration = .milliseconds(10)) -> SelectJoinRoomModel {
        SelectJoinRoomModel(context: upstream.context, autoAction: .init(userID: "@alice:select.test"), runtime: runtime, joinTimeout: joinTimeout)
    }
}

/// Upstream's join screen, which only notes what it's asked for.
private final class JoinRoomViewModelSpy: JoinRoomScreenViewModelType {
    private(set) var actions: [String] = []
    var onAction: () -> Void = { }
    
    init(mode: JoinRoomScreenMode) {
        super.init(initialViewState: JoinRoomScreenViewState(roomID: "!room:select.test", mode: mode))
    }
    
    override func process(viewAction: JoinRoomScreenViewAction) {
        actions.append("\(viewAction)")
        onAction()
    }
}
