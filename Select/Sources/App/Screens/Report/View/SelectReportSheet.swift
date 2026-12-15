//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// A complaint (Figma «Жалоба»): why, an optional comment, what goes to the moderators.
struct SelectReportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var model: SelectReportModel
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s16) {
                    VStack(spacing: 0) {
                        ForEach(SelectReportModel.Reason.allCases, id: \.self) { reason in
                            SelectListRow(title: reason.title, accessory: .radio(isSelected: model.reason == reason)) {
                                model.reason = reason
                            }
                        }
                    }
                    .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    
                    TextField(SL10n.screenSelectReportComment, text: $model.comment, axis: .vertical)
                        .lineLimit(2...5)
                        .padding(Spacing.s12)
                        .background(.select.bgInput, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    
                    Label(model.target.eventID == nil ? SL10n.screenSelectReportNoticeProfile : SL10n.screenSelectReportNoticeMessage,
                          systemImage: "info.circle")
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                }
                .padding(Spacing.s16)
            }
            .background(Color.select.bgScreen.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                Button(SL10n.actionSelectSendReport) {
                    Task {
                        await model.send()
                        if model.state == .sent {
                            dismiss()
                        }
                    }
                }
                .buttonStyle(.select(.danger, isLoading: model.state == .sending, fillsWidth: true))
                .disabled(model.reason == nil)
                .padding(Spacing.s16)
                .accessibilityIdentifier(SelectA11yIdentifiers.reportSend)
            }
            .navigationTitle(SL10n.screenSelectReportTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(SL10n.actionSelectCancel) { dismiss() }
                }
            }
            .alert(SL10n.screenSelectGroupManagementFailed, isPresented: .constant(model.state == .failed)) {
                Button(SL10n.actionSelectDone) { }
            }
        }
    }
}

// MARK: - Previews

struct SelectReportSheet_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectReportSheet(model: SelectReportModel(target: .init(targetUserID: "@bob:select.test", roomID: "!room", eventID: "$event"),
                                                   apiClient: SelectAPIClientMock(.existingUser)))
    }
}
