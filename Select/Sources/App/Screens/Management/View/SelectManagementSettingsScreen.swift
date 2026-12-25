//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Platform settings: cities, a tap on one edits it, a new city, the limits.
struct SelectManagementSettingsScreen: View {
    @Bindable var model: SelectManagementModel
    @State private var isAddingCity = false
    @State private var editingCity: EditedCity?
    @State private var isSavingLimits = false
    
    private struct EditedCity: Identifiable {
        let city: SelectAdminCity
        var id: String {
            city.id
        }
    }
    
    var body: some View {
        SelectNestedScreen(title: SL10n.screenSelectManagementSettings) {
            if model.failedItems.contains(.settings) || (model.failedItems.contains(.cities) && model.cities.isEmpty) {
                SelectManagementLoadError { await model.loadSettings() }
            } else {
                settings
            }
        }
        .task { await model.loadSettings() }
        .selectSheet(isPresented: $isAddingCity, background: .select.bgGrouped) {
            SelectCitySheet(city: nil, isWorking: model.isWorking) { name, code, isVisible in
                Task {
                    if await model.addCity(name: name, code: code, visible: isVisible) {
                        isAddingCity = false
                    }
                }
            } onCancel: {
                isAddingCity = false
            }
            .selectManagementSheet(model)
        }
        .selectSheet(item: $editingCity, background: .select.bgGrouped) { edited in
            SelectCitySheet(city: edited.city, isWorking: model.isWorking) { name, _, isVisible in
                Task {
                    if await model.updateCity(edited.city, name: name, visible: isVisible) {
                        editingCity = nil
                    }
                }
            } onCancel: {
                editingCity = nil
            }
            .selectManagementSheet(model)
        }
        .selectManagementFailureAlert(model, isCovered: isAddingCity || editingCity != nil)
    }
    
    @ViewBuilder
    private var settings: some View {
        VStack(spacing: Spacing.s8) {
            SelectSectionHeader(title: SL10n.screenSelectManagementCities)
            VStack(spacing: 0) {
                ForEach(model.cities, id: \.id) { city in
                    SelectListRow(title: city.name,
                                  subtitle: city.visible ? nil : SL10n.screenSelectManagementCityHidden,
                                  accessory: .detail(SL10n.screenSelectCityGroups(city.groupCount))) {
                        editingCity = EditedCity(city: city)
                    }
                }
                SelectListRow(title: SL10n.actionSelectAddCity, style: .accent) { isAddingCity = true }
                    .accessibilityIdentifier(SelectA11yIdentifiers.addCity)
            }
            .selectCard()
        }
        
        VStack(spacing: Spacing.s8) {
            SelectSectionHeader(title: SL10n.screenSelectManagementLimits)
            VStack(spacing: 0) {
                SelectManagementLimitRow(title: SL10n.screenSelectManagementLimitOtpPerHour, value: $model.settings.otpPerPhonePerHour)
                SelectManagementLimitRow(title: SL10n.screenSelectManagementLimitOtpResend, value: $model.settings.otpResendSeconds)
                SelectManagementLimitRow(title: SL10n.screenSelectManagementLimitOtpAttempts, value: $model.settings.otpMaxInvalidAttempts)
                SelectManagementLimitRow(title: SL10n.screenSelectManagementLimitContacts, value: $model.settings.contactsMatchDailyLimit)
            }
            .selectCard()
        }
        
        Button(SL10n.actionSelectSave) {
            isSavingLimits = true
            Task {
                await model.saveSettings()
                isSavingLimits = false
            }
        }
        .buttonStyle(.select(isLoading: isSavingLimits, fillsWidth: true))
    }
}

/// A limit with a field for its number, under the title at the accessibility text sizes.
private struct SelectManagementLimitRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @FocusState private var isFocused: Bool
    
    let title: String
    @Binding var value: Int?
    
    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
        layout {
            Text(title)
                .foregroundStyle(.select.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            TextField(title, value: $value, format: .number, prompt: Text(verbatim: "—"))
                .foregroundStyle(.select.textSecondary)
                .focused($isFocused)
                .keyboardType(.numberPad)
                .multilineTextAlignment(isStacked ? .leading : .trailing)
                .frame(width: isStacked ? nil : 80)
        }
        .font(.select.body)
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
        .frame(minHeight: 52)
        .overlay(alignment: .bottom) {
            SelectDivider()
                .padding(.leading, Spacing.s16)
        }
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
        .selectKeepsKeyboard()
    }
}

/// A new city or a change of one. The code, the city's ID, can't change later; without one it's made from the name.
struct SelectCitySheet: View {
    let city: SelectAdminCity?
    let isWorking: Bool
    let onSave: (_ name: String, _ code: String, _ isVisible: Bool) -> Void
    let onCancel: () -> Void
    
    @State private var name: String
    @State private var code: String
    @State private var isVisible: Bool
    
    /// `name` and `code` are what a new city starts with, for previews.
    init(city: SelectAdminCity?,
         name: String = "",
         code: String = "",
         isWorking: Bool = false,
         onSave: @escaping (String, String, Bool) -> Void,
         onCancel: @escaping () -> Void) {
        self.city = city
        self.isWorking = isWorking
        self.onSave = onSave
        self.onCancel = onCancel
        _name = State(initialValue: city?.name ?? name)
        _code = State(initialValue: code)
        _isVisible = State(initialValue: city?.visible ?? true)
    }
    
    var body: some View {
        SelectBottomSheet(title: city == nil ? SL10n.screenSelectManagementCityNew : SL10n.screenSelectManagementCityEdit,
                          isForm: true,
                          cancel: onCancel,
                          confirm: .init(title: city == nil ? SL10n.actionSelectAdd : SL10n.actionSelectSave,
                                         isEnabled: !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isWorking,
                                         accessibilityIdentifier: SelectA11yIdentifiers.citySave) { onSave(name, code, isVisible) }) {
            VStack(spacing: Spacing.s8) {
                VStack(spacing: 0) {
                    SelectFormField(title: SL10n.screenSelectCreateGroupName,
                                    placeholder: SL10n.screenSelectManagementCityName,
                                    text: $name,
                                    accessibilityIdentifier: SelectA11yIdentifiers.cityName)
                    SelectDivider()
                        .padding(.leading, Spacing.s16)
                    if city == nil {
                        SelectFormField(title: SL10n.screenSelectManagementCityCode, placeholder: SelectManagementModel.cityID(for: name), text: $code)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        SelectDivider()
                            .padding(.leading, Spacing.s16)
                    }
                    SelectListRow(title: SL10n.screenSelectManagementCityVisible, accessory: .toggle($isVisible))
                }
                .selectCard()
                if !isVisible {
                    Text(SL10n.screenSelectManagementCityHiddenFootnote)
                        .font(.select.caption)
                        .foregroundStyle(.select.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, Spacing.s16)
                }
            }
        }
    }
}

// MARK: - Previews

struct SelectManagementSettingsScreen_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        NavigationStack {
            SelectManagementSettingsScreen(model: SelectManagementFrames.model())
        }
        .previewDisplayName("Settings")
        NavigationStack {
            SelectManagementSettingsScreen(model: SelectManagementFixtures.model())
        }
        .previewDisplayName("Hidden city")
        NavigationStack {
            SelectManagementSettingsScreen(model: SelectManagementFrames.model())
        }
        // Down to the limits and «Сохранить» at the accessibility text sizes too.
        .previewLayout(.fixed(width: 402, height: 1900))
        .previewDisplayName("Limits")
        SelectCitySheet(city: nil, name: "Казань", code: "KZN", onSave: { _, _, _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("New city")
        SelectCitySheet(city: nil, onSave: { _, _, _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("New city, empty")
        SelectCitySheet(city: SelectManagementFrames.cities[0], onSave: { _, _, _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Edit city")
        SelectCitySheet(city: SelectManagementFixtures.cities[2], onSave: { _, _, _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Edit hidden city")
    }
}
