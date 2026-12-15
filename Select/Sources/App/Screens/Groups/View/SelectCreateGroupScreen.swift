//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import PhotosUI
import SwiftUI

/// A new group (Figma «Создание группы»): cover, name, city, description and type.
struct SelectCreateGroupScreen: View {
    @Bindable var model: SelectCreateGroupModel
    let cities: SelectCitiesModel
    let onCancel: () -> Void
    let onCreated: (String) -> Void
    
    @State private var photoItem: PhotosPickerItem?
    @State private var cover: Image?
    @State private var isPickingCity = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s16) {
                coverPicker
                details
                kindPicker
            }
            .padding(Spacing.s16)
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            Button(SL10n.actionSelectCreate) {
                Task {
                    if let roomID = await model.create() {
                        onCreated(roomID)
                    }
                }
            }
            .buttonStyle(.select(isLoading: model.state == .creating, fillsWidth: true))
            .disabled(!model.canCreate)
            .padding(Spacing.s16)
            .accessibilityIdentifier(SelectA11yIdentifiers.createGroupSubmit)
        }
        .navigationTitle(SL10n.screenSelectCreateGroupTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(SL10n.actionSelectCancel, action: onCancel)
            }
        }
        .sheet(isPresented: $isPickingCity) {
            SelectCityPickerSheet(model: cities)
        }
        .onChange(of: cities.selectedCityID, initial: true) { _, cityID in
            model.cityID = cityID
        }
        .onChange(of: photoItem) { _, item in
            Task {
                guard let data = try? await item?.loadTransferable(type: Data.self), let image = UIImage(data: data) else { return }
                model.coverData = data
                cover = Image(uiImage: image)
            }
        }
        .alert(SL10n.screenSelectCreateGroupFailed, isPresented: .constant(model.state == .failed)) {
            Button(SL10n.actionSelectDone) { }
        }
        .task { await cities.load() }
    }
    
    private var coverPicker: some View {
        PhotosPicker(selection: $photoItem, matching: .images) {
            ZStack {
                if let cover {
                    cover
                        .resizable()
                        .scaledToFill()
                } else {
                    VStack(spacing: Spacing.s8) {
                        SelectIconView(.camera, size: 28)
                        Text(SL10n.screenSelectCreateGroupCover)
                            .font(.select.captionEmphasis)
                    }
                    .foregroundStyle(.select.accent)
                }
            }
            .frame(width: 112, height: 112)
            .background(Color.select.accent.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Color.select.accent, lineWidth: 1.5)
            }
        }
        .accessibilityLabel(SL10n.screenSelectCreateGroupCover)
    }
    
    private var details: some View {
        VStack(spacing: 0) {
            HStack(spacing: Spacing.s8) {
                Text(SL10n.screenSelectCreateGroupName)
                Spacer()
                TextField(SL10n.screenSelectCreateGroupNamePlaceholder, text: $model.name)
                    .multilineTextAlignment(.trailing)
                    .accessibilityIdentifier(SelectA11yIdentifiers.createGroupName)
            }
            .formRow()
            Divider()
            Button { isPickingCity = true } label: {
                HStack(spacing: Spacing.s8) {
                    Text(SL10n.screenSelectCreateGroupCity)
                        .foregroundStyle(.select.textPrimary)
                    Spacer()
                    Text(cities.selectedCityID.flatMap(cities.city) ?? SL10n.screenSelectCreateGroupCityNone)
                        .foregroundStyle(.select.textSecondary)
                    SelectIconView(.caretRight, size: 16)
                        .foregroundStyle(.select.textSecondary)
                }
                .formRow()
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(SelectA11yIdentifiers.createGroupCity)
            Divider()
            VStack(alignment: .leading, spacing: Spacing.s4) {
                Text(SL10n.screenSelectCreateGroupDescription)
                TextField(SL10n.screenSelectCreateGroupDescriptionPlaceholder, text: $model.description, axis: .vertical)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
            }
            .formRow()
        }
        .font(.select.body)
        .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
    
    private var kindPicker: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            Text(SL10n.screenSelectCreateGroupKind)
                .font(.select.body)
            Picker(SL10n.screenSelectCreateGroupKind, selection: $model.kind) {
                Text(SL10n.screenSelectGroupKindOpen).tag(SelectGroupKind.open)
                Text(SL10n.screenSelectGroupKindClosedTitle).tag(SelectGroupKind.closed)
            }
            .pickerStyle(.segmented)
            Text(model.kind == .open ? SL10n.screenSelectCreateGroupKindOpenHint : SL10n.screenSelectCreateGroupKindClosedHint)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
        }
        .formRow()
        .background(.select.bgCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

private extension View {
    func formRow() -> some View {
        padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s12)
            .frame(minHeight: 52)
    }
}

// MARK: - Previews

struct SelectCreateGroupScreen_Previews: PreviewProvider, TestablePreview {
    static let apiClient = SelectAPIClientMock(.existingUser)
    
    static var previews: some View {
        NavigationStack {
            SelectCreateGroupScreen(model: SelectCreateGroupModel(apiClient: apiClient, groupRooms: nil),
                                    cities: SelectCitiesModel(apiClient: apiClient, userID: "@alice:select.test",
                                                              userDefaults: UserDefaults(suiteName: "previews") ?? .standard),
                                    onCancel: { },
                                    onCreated: { _ in })
        }
    }
}
