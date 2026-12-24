//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import SwiftUI
import Testing

struct SelectKeyboardDismisserTests {
    private let dismisser = SelectKeyboardDismisser()
    private let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
    private let content = UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
    
    init() {
        let controller = UIViewController()
        controller.view = content
        window.rootViewController = controller
        window.isHidden = false
    }
    
    @Test("A tap on an empty place closes the keyboard, a tap on a text field doesn't")
    func textField() {
        let field = UITextField(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        content.addSubview(field)
        
        #expect(dismisser.closesKeyboard(tapOn: content, at: CGPoint(x: 10, y: 200), in: window))
        #expect(!dismisser.closesKeyboard(tapOn: field, at: CGPoint(x: 10, y: 10), in: window))
    }
    
    @Test("A tap inside an area that keeps the keyboard, e.g. on «Отправить», doesn't close it")
    func keyboardArea() {
        let area = SelectKeyboardAreaView(frame: CGRect(x: 0, y: 400, width: 320, height: 80))
        content.addSubview(area)
        
        #expect(!dismisser.closesKeyboard(tapOn: content, at: CGPoint(x: 300, y: 440), in: window))
        #expect(dismisser.closesKeyboard(tapOn: content, at: CGPoint(x: 300, y: 390), in: window))
    }
    
    @Test("An area on a screen under a sheet doesn't keep the keyboard on a tap in the sheet")
    func coveredArea() {
        content.addSubview(SelectKeyboardAreaView(frame: CGRect(x: 0, y: 400, width: 320, height: 80)))
        let sheet = UIView(frame: window.bounds)
        let sheetController = UIViewController()
        sheetController.view = sheet
        window.addSubview(sheet)
        
        withExtendedLifetime(sheetController) {
            #expect(dismisser.closesKeyboard(tapOn: sheet, at: CGPoint(x: 300, y: 440), in: window))
        }
    }
    
    @Test("A tap on the system's edit menu, which is in the window itself, doesn't close the keyboard")
    func editMenu() {
        let menu = UIView(frame: CGRect(x: 0, y: 100, width: 100, height: 40))
        window.addSubview(menu)
        
        #expect(!dismisser.closesKeyboard(tapOn: menu, at: CGPoint(x: 10, y: 110), in: window))
    }
    
    @Test("The recogniser is added to a window once and lets the tap through")
    func install() throws {
        let count = window.gestureRecognizers?.count ?? 0
        
        dismisser.install(on: window)
        dismisser.install(on: window)
        
        let recognizers = try #require(window.gestureRecognizers)
        #expect(recognizers.count == count + 1)
        #expect(recognizers.last?.cancelsTouchesInView == false)
    }
}
