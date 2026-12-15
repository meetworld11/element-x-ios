//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import SwiftUI
import Testing

struct SelectRoomScreenTests {
    @Test("The composer offers photos, camera and files only: no polls or locations")
    func attachments() {
        let types = SelectComposerToolbar.attachments.map(\.type)
        
        #expect(types == [.photoLibrary, .camera, .file])
        #expect(!types.contains(.poll))
        #expect(!types.contains(.location))
    }
    
    @Test("The upstream room screen still holds its view models where the replacement reads them")
    func upstreamViewModels() {
        let viewModels = RoomScreen_Previews.makeViewModels()
        let roomScreen = RoomScreen(context: viewModels.room.context,
                                    timelineContext: viewModels.timeline.context,
                                    composerToolbar: ComposerToolbar(context: ComposerToolbarViewModel.mock().context))
        
        #expect(SelectMirror.observedObject("context", of: roomScreen, as: RoomScreenViewModelType.Context.self) === viewModels.room.context)
        #expect(SelectMirror.observedObject("timelineContext", of: roomScreen, as: TimelineViewModelType.Context.self) === viewModels.timeline.context)
    }
}
