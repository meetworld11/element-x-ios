//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import PhotosUI
import SwiftUI

/// A new group: cover, name, city, description and type. «Кто может писать» isn't in v1.
struct SelectCreateGroupScreen: View {
    @Bindable var model: SelectCreateGroupModel
    let cities: SelectCitiesModel
    let onCancel: () -> Void
    let onCreated: (String) -> Void
    
    /// The picked photo while it loads.
    @State private var photoItem: PhotosPickerItem?
    @State private var cover: Image?
    @State private var hasPhotoFailed = false
    @State private var isPickingCity = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s16) {
                coverPicker
                details
                kindPicker
            }
            .padding([.horizontal, .bottom], Spacing.s16)
            .disabled(model.state == .creating)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.select.bgGrouped)
        .selectBottomBar {
            Button(SL10n.actionSelectCreate) {
                Task {
                    if let roomID = await model.create() {
                        onCreated(roomID)
                    }
                }
            }
            .buttonStyle(.select(isLoading: model.state == .creating, fillsWidth: true))
            .disabled(!model.canCreate || photoItem != nil)
            .accessibilityIdentifier(SelectA11yIdentifiers.createGroupSubmit)
        }
        .selectNavigationTitle(SL10n.screenSelectCreateGroupTitle)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                // The server has the group once it's asked for: leaving wouldn't take it back.
                SelectHeaderButton(title: SL10n.actionSelectCancel, font: .select.body, action: onCancel)
                    .disabled(model.state == .creating)
            }
        }
        .selectSheet(isPresented: $isPickingCity, background: .select.bgGrouped) { cityPicker }
        .onChange(of: cities.selectedCityID, initial: true) { _, cityID in
            model.cityID = cityID
        }
        // Another pick cancels the load of the previous one.
        .task(id: photoItem) {
            guard let photoItem else { return }
            let data = try? await photoItem.loadTransferable(type: Data.self)
            guard !Task.isCancelled else { return }
            if let data, let image = UIImage(data: data) {
                model.coverData = data
                cover = Image(uiImage: image)
            } else {
                hasPhotoFailed = true
            }
            self.photoItem = nil
        }
        .alert(SL10n.screenSelectCreateGroupFailed, isPresented: hasFailed) {
            Button(SL10n.actionSelectDone) { }
        }
        .alert(SL10n.commonSelectErrorPhoto, isPresented: $hasPhotoFailed) {
            Button(SL10n.actionSelectDone) { }
        }
        .task { await cities.load() }
    }
    
    private var hasFailed: Binding<Bool> {
        Binding { model.state == .failed } set: { _ in model.dismissFailure() }
    }
    
    private var coverPicker: some View {
        PhotosPicker(selection: $photoItem, matching: .images) {
            VStack(spacing: Spacing.s8) {
                ZStack {
                    Color.select.accentSubtle
                    if let cover {
                        cover
                            .resizable()
                            .scaledToFill()
                    } else {
                        SelectIconView(.photo, size: 32, relativeTo: .largeTitle)
                    }
                    if photoItem != nil {
                        ProgressView()
                    }
                }
                .frame(width: 104, height: 104)
                .clipShape(SelectAvatar.shape(side: 104, isGroup: true))
                // A filled photo is larger than its clip, and would take the taps of the form.
                .contentShape(Rectangle())
                Text(cover == nil ? SL10n.screenSelectCreateGroupCover : SL10n.actionSelectEdit)
                    .font(.select.bodyEmphasis)
            }
            .foregroundStyle(.select.accent)
        }
        .accessibilityLabel(SL10n.screenSelectCreateGroupCover)
    }
    
    private var details: some View {
        VStack(spacing: 0) {
            SelectFormField(title: SL10n.screenSelectCreateGroupName,
                            placeholder: SL10n.screenSelectCreateGroupNamePlaceholder,
                            text: $model.name,
                            accessibilityIdentifier: SelectA11yIdentifiers.createGroupName)
            SelectDivider()
                .padding(.leading, Spacing.s16)
            Button {
                isPickingCity = true
            } label: {
                HStack(spacing: Spacing.s8) {
                    Text(SL10n.screenSelectCreateGroupCity)
                        .foregroundStyle(.select.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(cities.selectedCityID.flatMap(cities.cityName) ?? SL10n.screenSelectCreateGroupCityNone)
                        .foregroundStyle(cities.selectedCityID == nil ? .select.textSecondary : .select.textPrimary)
                    SelectIconView(.caretRight, size: 16)
                        .foregroundStyle(.select.textSecondary)
                }
                .font(.select.body)
                .padding(.horizontal, Spacing.s16)
                .padding(.vertical, Spacing.s8)
                .frame(minHeight: 52)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(allCities.isEmpty)
            .accessibilityIdentifier(SelectA11yIdentifiers.createGroupCity)
            SelectDivider()
                .padding(.leading, Spacing.s16)
            SelectFormField(title: SL10n.screenSelectCreateGroupDescription,
                            placeholder: SL10n.screenSelectCreateGroupDescriptionPlaceholder,
                            text: $model.description,
                            isLongText: true)
        }
        .selectCard()
    }
    
    private var allCities: [SelectCity] {
        cities.sections(matching: "").flatMap(\.cities)
    }
    
    private var cityPicker: some View {
        SelectBottomSheet(title: SL10n.screenSelectCreateGroupCity, isForm: true, cancel: { isPickingCity = false }, content: {
            VStack(spacing: 0) {
                ForEach(allCities, id: \.id) { city in
                    SelectListRow(title: city.name, accessory: .radio(isSelected: city.id == cities.selectedCityID)) {
                        cities.select(city.id)
                        isPickingCity = false
                    }
                }
            }
            .selectCard()
        })
    }
    
    private var kindPicker: some View {
        VStack(spacing: Spacing.s8) {
            SelectSectionHeader(title: SL10n.screenSelectCreateGroupKind)
            VStack(spacing: 0) {
                SelectListRow(title: SL10n.screenSelectGroupKindOpen,
                              subtitle: SL10n.screenSelectCreateGroupKindOpenHint,
                              accessory: .radio(isSelected: model.kind == .open)) { model.kind = .open }
                SelectListRow(title: SL10n.screenSelectGroupKindClosedTitle,
                              subtitle: SL10n.screenSelectCreateGroupKindClosedHint,
                              accessory: .radio(isSelected: model.kind == .closed)) { model.kind = .closed }
            }
            .selectCard()
        }
    }
}

// MARK: - Previews

struct SelectCreateGroupScreen_Previews: PreviewProvider, TestablePreview {
    static let apiClient = SelectAPIClientMock(.existingUser)
    
    static var previews: some View {
        screen(model: SelectCreateGroupModel(apiClient: apiClient, groupRooms: nil), cityID: nil)
            .previewDisplayName("New")
        screen(model: filledModel(kind: .open), cityID: "moscow")
            .previewDisplayName("Filled")
        screen(model: filledModel(kind: .closed), cityID: "moscow")
            .previewDisplayName("Closed")
    }
    
    static func screen(model: SelectCreateGroupModel, cityID: String?) -> some View {
        NavigationStack {
            SelectCreateGroupScreen(model: model,
                                    cities: SelectGroupFixtures.citiesModel(apiClient: apiClient, selectedCityID: cityID),
                                    onCancel: { },
                                    onCreated: { _ in })
        }
    }
    
    static func filledModel(kind: SelectGroupKind) -> SelectCreateGroupModel {
        let model = SelectCreateGroupModel(apiClient: apiClient, groupRooms: nil)
        model.name = "Ужины в центре"
        model.cityID = "moscow"
        model.description = "Ужины и встречи в центре города"
        model.kind = kind
        return model
    }
}
