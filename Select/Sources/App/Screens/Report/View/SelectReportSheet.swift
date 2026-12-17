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
        SelectBottomSheet(title: model.target.name.map(SL10n.screenSelectReportTitleName) ?? SL10n.screenSelectReportTitle,
                          message: model.target.name.map(SL10n.screenSelectReportMessageName) ?? SL10n.screenSelectReportMessage,
                          titleFont: .select.titleSection) {
            VStack(spacing: 0) {
                ForEach(SelectReportModel.Reason.allCases, id: \.self) { reason in
                    SelectListRow(title: reason.title, accessory: .radio(isSelected: model.reason == reason), minHeight: 48) {
                        model.reason = reason
                    }
                }
            }
            .selectCard()
            
            VStack(spacing: Spacing.s8) {
                SelectSectionHeader(title: SL10n.screenSelectReportCommentTitle)
                SelectReportCommentField(text: $model.comment)
            }
            
            Text(model.target.eventID == nil ? SL10n.screenSelectReportNoticeProfile : SL10n.screenSelectReportNoticeMessage)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 0) {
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

private struct SelectReportCommentField: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Binding var text: String
    
    var body: some View {
        // Room for the whole hint, which takes more lines at accessibility sizes.
        SelectTextArea(placeholder: SL10n.screenSelectReportComment, text: $text, lineLimit: dynamicTypeSize.isAccessibilitySize ? 6...10 : 3...5)
            // Three lines of SF Pro are lower than the field in Figma.
            .frame(minHeight: 96, alignment: .top)
            .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
    }
}

// MARK: - Previews

struct SelectReportSheet_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectReportForm(model: model(reason: .minor, name: "Ольга Соколова")) { }
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Reason picked")
        SelectReportForm(model: model(reason: nil)) { }
            .previewLayout(.sizeThatFits)
            .previewDisplayName("New")
    }
    
    static func model(reason: SelectReportModel.Reason?, name: String? = nil) -> SelectReportModel {
        let model = SelectReportModel(target: .init(targetUserID: "@olga:select.test", name: name, roomID: "!room", eventID: "$event"),
                                      apiClient: SelectAPIClientMock(.existingUser))
        model.reason = reason
        return model
    }
}
