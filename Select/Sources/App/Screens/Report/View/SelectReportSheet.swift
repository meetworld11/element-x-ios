//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A complaint (Figma «Жалоба» 1:880): why, an optional comment, what goes to the moderators.
struct SelectReportSheet: View {
    @Environment(\.dismiss) private var dismiss
    /// The sheet's own: the screen below makes a new one on each of its updates, e.g. for every new message.
    @State var model: SelectReportModel
    
    var body: some View {
        SelectReportForm(model: model) { dismiss() }
            .modifier(SelectBottomSheetPresentation())
            .alert(SL10n.screenSelectGroupManagementFailed, isPresented: hasFailed) {
                Button(SL10n.actionSelectDone) { }
            }
    }
    
    private var hasFailed: Binding<Bool> {
        Binding { model.state == .failed } set: { _ in model.dismissFailure() }
    }
}

private struct SelectReportForm: View {
    @Bindable var model: SelectReportModel
    let onClose: () -> Void
    
    var body: some View {
        SelectBottomSheet(title: SL10n.screenSelectReportTitle, message: SL10n.screenSelectReportMessage) {
            VStack(spacing: 0) {
                ForEach(SelectReportModel.Reason.allCases, id: \.self) { reason in
                    SelectListRow(title: reason.title, accessory: .radio(isSelected: model.reason == reason)) {
                        model.reason = reason
                    }
                }
            }
            .selectCard()
            
            VStack(spacing: Spacing.s8) {
                SelectSectionHeader(title: SL10n.screenSelectReportCommentTitle)
                SelectTextArea(placeholder: SL10n.screenSelectReportComment, text: $model.comment, lineLimit: 3...5)
            }
            
            Text(model.target.eventID == nil ? SL10n.screenSelectReportNoticeProfile : SL10n.screenSelectReportNoticeMessage)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: Spacing.s4) {
                Button(SL10n.actionSelectSendReport) {
                    Task {
                        await model.send()
                        if model.state == .sent {
                            onClose()
                        }
                    }
                }
                .buttonStyle(.select(.danger, isLoading: model.state == .sending, fillsWidth: true))
                .disabled(model.reason == nil)
                .accessibilityIdentifier(SelectA11yIdentifiers.reportSend)
                Button(SL10n.actionSelectCancel, action: onClose)
                    .buttonStyle(.select(.text, fillsWidth: true))
            }
        }
    }
}

// MARK: - Previews

struct SelectReportSheet_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectReportForm(model: model(reason: .minor)) { }
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Reason picked")
        SelectReportForm(model: model(reason: nil)) { }
            .previewLayout(.sizeThatFits)
            .previewDisplayName("New")
    }
    
    static func model(reason: SelectReportModel.Reason?) -> SelectReportModel {
        let model = SelectReportModel(target: .init(targetUserID: "@bob:select.test", roomID: "!room", eventID: "$event"),
                                      apiClient: SelectAPIClientMock(.existingUser))
        model.reason = reason
        return model
    }
}
