//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

@testable import ElementX
import SwiftUI
import Testing

struct SelectTimelineContentTests {
    // MARK: - Sizes
    
    @Test("The bubbles' widths are the frames': direct chats, groups by the side, and a letter wider than both")
    func bubbleWidths() {
        #expect(SelectBubbleLayout.maxWidth(isDM: true, isOutgoing: true, textLength: 20) == 289)
        #expect(SelectBubbleLayout.maxWidth(isDM: false, isOutgoing: true, textLength: 20) == 311)
        #expect(SelectBubbleLayout.maxWidth(isDM: false, isOutgoing: false, textLength: 20) == 271)
        #expect(SelectBubbleLayout.maxWidth(isDM: true, isOutgoing: false, textLength: SelectBubbleLayout.longTextLength) == 289)
        #expect(SelectBubbleLayout.maxWidth(isDM: true, isOutgoing: false, textLength: SelectBubbleLayout.longTextLength + 1) == 341)
    }
    
    @Test("A photo keeps its proportions within the bubble; extreme ones are cropped, unknown ones get the default",
          arguments: [(CGSize(width: 800, height: 600), CGSize(width: 277, height: 208)),
                      (CGSize(width: 600, height: 600), CGSize(width: 277, height: 277)),
                      (CGSize(width: 1080, height: 1920), CGSize(width: 203, height: 360)),
                      (CGSize(width: 4000, height: 200), CGSize(width: 277, height: 120)),
                      (CGSize(width: 10, height: 10), CGSize(width: 120, height: 120)),
                      (CGSize.zero, CGSize(width: 240, height: 180))])
    func mediaSize(original: CGSize, expected: CGSize) {
        #expect(SelectBubbleLayout.mediaSize(of: original, maxWidth: 277) == expected)
    }
    
    // MARK: - Text
    
    @Test("Blank lines split a message into paragraphs without empty ones")
    func paragraphs() {
        func paragraphs(_ text: String) -> [String] {
            SelectMessageText.paragraphs(of: AttributedString(text)).map { String($0.characters) }
        }
        
        #expect(paragraphs("Буду в 21:00") == ["Буду в 21:00"])
        #expect(paragraphs("Первое\nвторая строка\n\nВторое") == ["Первое\nвторая строка", "Второе"])
        #expect(paragraphs("\n\nПервое\n\n\n\nВторое\n") == ["Первое", "Второе"])
        #expect(paragraphs("") == [])
    }
    
    @Test("A link keeps working in its paragraph")
    func paragraphLinks() {
        var link = AttributedString("belyi-most.ru")
        link.link = URL(string: "https://belyi-most.ru")
        
        let paragraphs = SelectMessageText.paragraphs(of: AttributedString("Меню:\n\n") + link)
        
        #expect(paragraphs.last?.runs.first?.link == URL(string: "https://belyi-most.ru"))
    }
    
    @Test("The links are listed with their text for VoiceOver, one with a bold word in it as a single link")
    func links() throws {
        let menuURL = try #require(URL(string: "https://belyi-most.ru/menu"))
        let mapURL = try #require(URL(string: "https://belyi-most.ru/map"))
        var menu = AttributedString("Меню на март")
        menu.link = menuURL
        let bold = try #require(menu.range(of: "март"))
        menu[bold].inlinePresentationIntent = .stronglyEmphasized
        var map = AttributedString("карта")
        map.link = mapURL
        
        let links = SelectMessageText.links(in: [AttributedString("Смотри: ") + menu, map, AttributedString("Жду")])
        
        #expect(links.map(\.title) == ["Меню на март", "карта"])
        #expect(links.map(\.url) == [menuURL, mapURL])
    }
    
    @Test("The pill of a mention becomes a name with the same link, the text around it stays")
    func pills() {
        var pill = AttributedString("\u{FFFC}")
        pill.link = URL(string: "https://matrix.to/#/@olga:select.test")
        
        let text = SelectMessageText.replacingPills(in: AttributedString("Привет, ") + pill + AttributedString("!")) { _ in "@Ольга" }
        
        #expect(String(text.characters) == "Привет, @Ольга!")
        let link = text.runs.first { $0.link != nil }
        #expect(link.map { String(text[$0.range].characters) } == "@Ольга")
        #expect(link?.link == pill.link)
    }
    
    @Test("Bold, italic and code of other clients keep their look")
    func styles() throws {
        let expectations: [(html: String, intent: InlinePresentationIntent)] = [("<strong>Ужин</strong>", .stronglyEmphasized),
                                                                                ("<em>Ужин</em>", .emphasized),
                                                                                ("<code>Ужин</code>", .code)]
        
        for (html, intent) in expectations {
            let text = try #require(AttributedStringBuilder(mentionBuilder: MentionBuilder()).fromHTML("Наш \(html) сегодня"))
            
            let styled = SelectMessageText.styled(text)
            
            #expect(String(styled.characters) == "Наш Ужин сегодня")
            #expect(styled.runs.compactMap(\.inlinePresentationIntent) == [intent])
            #expect(styled.runs.allSatisfy { $0.uiKit.font == nil }, "A UIKit font wouldn't follow the text size")
        }
    }
    
    /// Not from HTML: for nested tags the upstream parser keeps only the inner style.
    @Test("Text both bold and italic keeps both")
    func combinedStyles() throws {
        let descriptor = try #require(UIFont.systemFont(ofSize: 17).fontDescriptor.withSymbolicTraits([.traitBold, .traitItalic]))
        var text = AttributedString("Ужин")
        text.uiKit.font = UIFont(descriptor: descriptor, size: 17)
        
        #expect(SelectMessageText.styled(text).runs.compactMap(\.inlinePresentationIntent) == [[.stronglyEmphasized, .emphasized]])
    }
    
    @Test("Underlined and crossed out text stays so, plain text has no style")
    func lines() throws {
        let text = try #require(AttributedStringBuilder(mentionBuilder: MentionBuilder()).fromHTML("<u>Ужин</u> <del>обед</del>"))
        
        let styled = SelectMessageText.styled(text)
        
        #expect(styled.runs.compactMap(\.swiftUI.underlineStyle) == [.single])
        #expect(styled.runs.compactMap(\.swiftUI.strikethroughStyle) == [.single])
        #expect(SelectMessageText.styled(AttributedString("Ужин")) == AttributedString("Ужин"))
    }
    
    @Test("A person without a name has the start of their ID for a photo")
    func initials() {
        #expect(SelectAvatar.initials(of: "Анна Петрова") == "АП")
        #expect(SelectAvatar.initials(of: "Анна Петрова", maxCount: 1) == "А")
        #expect(SelectAvatar.initials(of: "@anna:select.test") == "A")
        #expect(SelectAvatar.initials(of: "@79161234567:select.test") == "7")
        #expect(SelectAvatar.initials(of: "") == "")
    }
    
    @Test("A blank caption is no caption")
    func caption() {
        #expect(SelectMessageText.caption(nil, formatted: nil) == nil)
        #expect(SelectMessageText.caption(" ", formatted: AttributedString(" ")) == nil)
        #expect(SelectMessageText.caption("Ужин", formatted: nil) == AttributedString("Ужин"))
    }
    
    // MARK: - Files and voice messages
    
    @Test("A file shows its size, or its type when the size is unknown")
    func fileDetail() {
        #expect(SelectFile.detail(filename: "Меню.pdf", size: 2_400_000) == UInt(2_400_000).formatted(.byteCount(style: .file)))
        #expect(SelectFile.detail(filename: "Меню.pdf", size: nil) == "PDF")
    }
    
    @Test("A voice message shows its length, then how much of it was played")
    func voiceTime() {
        #expect(SelectVoiceMessage.time(duration: 14, progress: 0) == "0:14")
        #expect(SelectVoiceMessage.time(duration: 14, progress: 6 / 14) == SL10n.screenSelectTimelineVoiceProgress("0:06", "0:14"))
        #expect(SelectVoiceMessage.format(75) == "1:15")
        #expect(SelectVoiceMessage.format(3725) == "1:02:05")
    }
    
    @Test("VoiceOver moves a voice message by a tenth, not past its ends",
          arguments: [(0.5, true, 0.6), (0.5, false, 0.4), (0.95, true, 1.0), (0.05, false, 0.0)])
    func voiceSeeking(progress: Double, isForward: Bool, expected: Double) {
        #expect(abs(SelectVoiceMessage.progress(after: progress, isForward: isForward) - expected) < 0.001)
    }
    
    @Test("The waveform is as long as the message, within limits")
    func waveformWidth() {
        #expect(SelectVoiceMessage.waveformWidth(duration: 14) == 126)
        #expect(SelectVoiceMessage.waveformWidth(duration: 1) == 80)
        #expect(SelectVoiceMessage.waveformWidth(duration: 600) == 200)
    }
    
    @Test("The waveform fills the bars it gets, relative to its loudest moment")
    func waveform() {
        #expect(SelectVoiceMessage.levels(of: [0, 100, 400, 200], count: 4) == [0, 0.25, 1, 0.5])
        #expect(SelectVoiceMessage.levels(of: [0, 100, 400, 200], count: 2) == [0, 1])
        #expect(SelectVoiceMessage.levels(of: [100, 400], count: 4) == [0.25, 0.25, 1, 1])
        #expect(SelectVoiceMessage.levels(of: [], count: 3) == [0, 0, 0])
        #expect(SelectVoiceMessage.levels(of: [100], count: 0) == [])
    }
}
