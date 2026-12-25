//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The round button inside the message field: records, sends or saves an edit.
struct SelectComposerButton: View {
    enum Kind: CaseIterable {
        /// A voice message.
        case record
        /// A message, an answer or picked files.
        case send
        /// An edited message.
        case saveEdit
    }
    
    @Environment(\.isEnabled) private var isEnabled
    let kind: Kind
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            SelectIconView(icon, size: 20)
                // The circle keeps its size, so the icon can't outgrow it.
                .dynamicTypeSize(...DynamicTypeSize.large)
                .foregroundStyle(.select.textOnAccent)
                .frame(width: 38, height: 38)
                .background(Color.select.accent.opacity(isEnabled ? 1 : 0.4), in: Circle())
                // 44 pt to the touch.
                .contentShape(Rectangle().inset(by: -Spacing.s3))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(kind == .record ? SL10n.a11yRecordVoice : SL10n.a11ySend)
    }
    
    private var icon: SelectIcon {
        switch kind {
        case .record: .microphoneFill
        case .send: .arrowUpBold
        case .saveEdit: .checkBold
        }
    }
}

/// Instead of the composer: why the user can't write here, with what can be done about it.
struct SelectComposerNotice: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isAboveHomeIndicator = true
    
    /// Markdown: the emphasised part is semibold.
    let text: String
    var actionTitle: String?
    var action: () -> Void = { }
    
    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: Spacing.s10))
        layout {
            HStack(spacing: Spacing.s10) {
                SelectIconView(.lockSimple, size: 20, relativeTo: .subheadline)
                    .foregroundStyle(.select.textSecondary)
                Text(styledText)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let actionTitle {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.select.bodySecondaryEmphasis)
                        .foregroundStyle(.select.accent)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, actionTitle == nil || isStacked ? Spacing.s14 : Spacing.s4)
        .selectGlass(in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
        .accessibilityElement(children: actionTitle == nil ? .combine : .contain)
        .padding(.horizontal, Spacing.s12)
        .padding(.top, Spacing.s8)
        .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s8)
        .selectComposerBar()
        .selectReadHomeIndicator($isAboveHomeIndicator)
    }
    
    private var styledText: AttributedString {
        guard var styled = try? AttributedString(markdown: text) else { return AttributedString(text) }
        for run in styled.runs where run.inlinePresentationIntent?.contains(.stronglyEmphasized) == true {
            // The intent alone would be bold.
            styled[run.range].inlinePresentationIntent = nil
            styled[run.range].swiftUI.font = .select.bodySecondaryEmphasis
        }
        return styled
    }
}

extension View {
    /// The place of the composer at the bottom of a chat: the messages fade out under its glass.
    func selectComposerBar(background: Color = .select.bgTimeline) -> some View {
        self.background {
            LinearGradient(stops: [.init(color: background.opacity(0), location: 0), .init(color: background, location: 0.3)],
                           startPoint: .top,
                           endPoint: .bottom)
                .ignoresSafeArea(edges: .bottom)
                .allowsHitTesting(false)
        }
    }
}

// MARK: - Previews

struct SelectComposer_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectComposerNotice(text: "Писать в этой группе могут только админы")
            SelectComposerNotice(text: "**Нельзя написать:** пользователь принимает сообщения только от участников общих групп")
            SelectComposerNotice(text: "Вы заблокировали этого человека", actionTitle: "Разблокировать")
            HStack(spacing: Spacing.s16) {
                ForEach(SelectComposerButton.Kind.allCases, id: \.self) { kind in
                    SelectComposerButton(kind: kind) { }
                }
                SelectComposerButton(kind: .send) { }
                    .disabled(true)
            }
        }
        .padding(.vertical, Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
