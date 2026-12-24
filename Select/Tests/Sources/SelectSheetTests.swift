//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import SwiftUI
import Testing

struct SelectSheetTests {
    private let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
    
    @Test("A sheet closed before it appeared reports that it's gone, so its cover doesn't stay over the screen")
    func closedBeforeAppearing() async {
        await waitForConfirmation("The sheet is gone") { confirmation in
            window.rootViewController = UIHostingController(rootView: SelectSheetContainer(isPresented: false) { } onClosed: {
                confirmation()
            } content: {
                Text("Город")
            })
            window.isHidden = false
        }
    }
}
