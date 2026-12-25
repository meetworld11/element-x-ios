//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The message composer (Figma `Composer`, 2014:68; 1:560, 1:5931): attach, the field, then record or send.
///
/// With a `disabledNotice` it only says why the user can't write here.
struct SelectComposer: View {
    let placeholder: String
    @Binding var text: String
    var disabledNotice: String?
    var onAttach: () -> Void = { }
    var onRecord: () -> Void = { }
    var onSend: () -> Void = { }
    
    var body: some View {
        if let disabledNotice {
            SelectComposerNotice(text: disabledNotice)
        } else {
            editor
        }
    }
    
    private var editor: some View {
        HStack(alignment: .bottom, spacing: Spacing.s8) {
            Button(action: onAttach) {
                SelectIconView(.paperclip)
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    .foregroundStyle(.select.textSecondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(SL10n.a11yAttach)
            
            TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(.select.textSecondary), axis: .vertical)
                .lineLimit(1...5)
                .font(.select.body)
                .foregroundStyle(.select.textPrimary)
                .tint(.select.accent)
                .padding(.horizontal, Spacing.s16)
                .padding(.vertical, Spacing.s8)
                .frame(minHeight: 40)
                .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .padding(.vertical, Spacing.s2)
            
            if text.isEmpty {
                SelectComposerButton(kind: .record, action: onRecord)
            } else {
                SelectComposerButton(kind: .send, action: onSend)
            }
        }
        .padding(.horizontal, Spacing.s12)
        .padding(.vertical, Spacing.s8)
        .selectComposerBar()
    }
}

/// The round button at the end of the composer.
struct SelectComposerButton: View {
    enum Kind: CaseIterable {
        /// A voice message (1:560).
        case record
        /// A new message (1:5931).
        case send
        /// An answer (1:5996).
        case sendReply
        /// Picked files (1:6495).
        case sendFiles
        /// An edited message (1:6074).
        case saveEdit
    }
    
    let kind: Kind
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            SelectIconView(icon, size: 20)
                // The circle keeps its size, so the icon can't outgrow it.
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .foregroundStyle(kind == .send ? .select.textOnBadge : .select.textOnAccent)
                .frame(minWidth: 44, minHeight: 44)
                .background(kind == .send ? Color.select.badgeAdmin : Color.select.accent, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(kind == .record ? SL10n.a11yRecordVoice : SL10n.a11ySend)
    }
    
    private var icon: SelectIcon {
        switch kind {
        case .record: .microphoneFill
        case .send: .arrowUpBold
        case .sendReply: .paperPlaneTiltFill
        case .sendFiles: .paperPlaneRightFill
        case .saveEdit: .checkBold
        }
    }
}

/// Instead of the composer: why the user can't write here (1:626, 1:770).
struct SelectComposerNotice: View {
    @State private var isAboveHomeIndicator = true
    
    /// Markdown: the emphasised part is semibold.
    let text: String
    
    var body: some View {
        HStack(spacing: Spacing.s12) {
            SelectIconView(.lockSimple, size: 20, relativeTo: .subheadline)
                .foregroundStyle(.select.badgeAdmin)
            Text(styledText)
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
        .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
        .padding(.horizontal, Spacing.s16)
        .padding(.top, Spacing.s12)
        .padding(.bottom, isAboveHomeIndicator ? 0 : Spacing.s12)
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
    /// The bar at the bottom of a chat: the card's background down to the edge of the screen and a line on top.
    func selectComposerBar() -> some View {
        background(Color.select.bgCard.ignoresSafeArea(edges: .bottom))
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(.select.borderDivider)
                    .frame(height: 1)
            }
    }
}

// MARK: - Previews

struct SelectComposer_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        VStack(spacing: Spacing.s16) {
            SelectComposer(placeholder: "Сообщение", text: .constant(""))
            SelectComposer(placeholder: "Сообщение", text: .constant("Давай в 21:00, центр"))
            SelectComposer(placeholder: "Сообщение", text: .constant(""), disabledNotice: "Писать в этой группе могут только админы")
            SelectComposerNotice(text: "**Нельзя написать:** пользователь принимает сообщения только от участников общих групп")
            HStack(spacing: Spacing.s8) {
                ForEach(SelectComposerButton.Kind.allCases, id: \.self) { kind in
                    SelectComposerButton(kind: kind) { }
                }
            }
        }
        .padding(.vertical, Spacing.s16)
        .background(Color.select.bgTimeline)
        .previewLayout(.sizeThatFits)
    }
}
