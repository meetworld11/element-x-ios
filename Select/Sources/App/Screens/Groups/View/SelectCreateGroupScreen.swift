//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import PhotosUI
import SwiftUI

/// A new group (Figma «Создание группы» 1:1079): cover, name, city, description and type. «Кто может писать» isn't in v1.
struct SelectCreateGroupScreen: View {
    @Bindable var model: SelectCreateGroupModel
    let cities: SelectCitiesModel
    let onCancel: () -> Void
    let onCreated: (String) -> Void
    
    @State private var photoItem: PhotosPickerItem?
    @State private var cover: Image?
    
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s16) {
                coverPicker
                details
                kindPicker
            }
            .padding([.horizontal, .bottom], Spacing.s16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.select.bgScreen.ignoresSafeArea())
        .selectBottomBar {
            Button(SL10n.actionSelectCreate) {
                Task {
                    if let roomID = await model.create() {
                        onCreated(roomID)
                    }
                }
            }
            .buttonStyle(.select(isLoading: model.state == .creating, fillsWidth: true))
            .disabled(!model.canCreate)
            .accessibilityIdentifier(SelectA11yIdentifiers.createGroupSubmit)
        }
        .navigationTitle(SL10n.screenSelectCreateGroupTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                SelectHeaderButton(title: SL10n.actionSelectCancel, font: .select.body, action: onCancel)
            }
            // The system title is black.
            ToolbarItem(placement: .principal) {
                Text(SL10n.screenSelectCreateGroupTitle)
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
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
        .alert(SL10n.screenSelectCreateGroupFailed, isPresented: hasFailed) {
            Button(SL10n.actionSelectDone) { }
        }
        .task { await cities.load() }
    }
    
    private var hasFailed: Binding<Bool> {
        Binding { model.state == .failed } set: { _ in model.dismissFailure() }
    }
    
    private var coverPicker: some View {
        PhotosPicker(selection: $photoItem, matching: .images) {
            ZStack {
                if let cover {
                    cover
                        .resizable()
                        .scaledToFill()
                        .frame(width: 140, height: 144)
                } else {
                    VStack(spacing: Spacing.s4) {
                        SelectIconView(.photoSquare, size: 28)
                        Text(SL10n.screenSelectCreateGroupCover)
                            .font(.select.captionMedium)
                    }
                    .foregroundStyle(.select.accent)
                    .padding(.horizontal, Spacing.s12)
                    // Wider with a large text.
                    .frame(minWidth: 140, minHeight: 144)
                }
            }
            .background(Color.select.accent.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Color.select.accent.opacity(0.5), lineWidth: 2)
            }
        }
        .accessibilityLabel(SL10n.screenSelectCreateGroupCover)
    }
    
    private var details: some View {
        VStack(spacing: 0) {
            SelectGroupNameRow(name: $model.name)
                .formRow()
            SelectDivider()
            Menu {
                ForEach(cities.sections(matching: "").flatMap(\.cities), id: \.id) { city in
                    Button(city.name) { cities.select(city.id) }
                }
            } label: {
                HStack(spacing: Spacing.s4) {
                    Text(SL10n.screenSelectCreateGroupCity)
                        .foregroundStyle(.select.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(cities.selectedCityID.flatMap(cities.city) ?? SL10n.screenSelectCreateGroupCityNone)
                        .foregroundStyle(.select.textSecondary)
                    SelectIconView(.caretRight, size: 16)
                        .foregroundStyle(.select.textSecondary)
                }
                .formRow()
                .contentShape(Rectangle())
            }
            .accessibilityIdentifier(SelectA11yIdentifiers.createGroupCity)
            SelectDivider()
            VStack(alignment: .leading, spacing: Spacing.s4) {
                Text(SL10n.screenSelectCreateGroupDescription)
                    .foregroundStyle(.select.textPrimary)
                    .accessibilityHidden(true)
                TextField(SL10n.screenSelectCreateGroupDescription, text: $model.description,
                          prompt: Text(SL10n.screenSelectCreateGroupDescriptionPlaceholder).foregroundStyle(.select.textSecondary), axis: .vertical)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .formRow()
        }
        .font(.select.body)
        .tint(.select.accent)
        .selectCard()
    }
    
    private var kindPicker: some View {
        VStack(alignment: .leading, spacing: Spacing.s8) {
            Text(SL10n.screenSelectCreateGroupKind)
                .font(.select.body)
                .foregroundStyle(.select.textPrimary)
            SelectSegmentedControl(segments: [.init(value: SelectGroupKind.open, title: SL10n.screenSelectGroupKindOpen),
                                              .init(value: .closed, title: SL10n.screenSelectGroupKindClosedTitle)],
                                   selection: $model.kind,
                                   segmentHeight: 36)
            Text(model.kind == .open ? SL10n.screenSelectCreateGroupKindOpenHint : SL10n.screenSelectCreateGroupKindClosedHint)
                .font(.select.caption)
                .foregroundStyle(.select.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .formRow()
        .selectCard()
    }
}

/// The name with its title on the left, above the field at the accessibility sizes.
private struct SelectGroupNameRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Binding var name: String
    
    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        layout {
            Text(SL10n.screenSelectCreateGroupName)
                .foregroundStyle(.select.textPrimary)
            TextField(SL10n.screenSelectCreateGroupName, text: $name,
                      prompt: Text(SL10n.screenSelectCreateGroupNamePlaceholder).foregroundStyle(.select.textSecondary))
                .foregroundStyle(.select.textSecondary)
                .multilineTextAlignment(isStacked ? .leading : .trailing)
                .accessibilityIdentifier(SelectA11yIdentifiers.createGroupName)
        }
    }
}

private extension View {
    func formRow() -> some View {
        padding(.horizontal, Spacing.s16)
            .padding(.vertical, Spacing.s12)
            .frame(minHeight: 48)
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
