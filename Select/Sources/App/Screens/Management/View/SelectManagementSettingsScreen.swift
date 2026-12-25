//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Platform settings (Figma «Настройки платформы» 1:1456): cities with their names and visibility, a new city, the
/// limits. Figma's rules text and support nick aren't in the backend's settings.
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
        .selectSheet(isPresented: $isAddingCity) {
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
        .selectSheet(item: $editingCity) { edited in
            SelectCitySheet(city: edited.city, isWorking: model.isWorking) { name, _, isVisible in
                Task {
                    if await model.updateCity(edited.city, name: name, visible: isVisible) {
                        editingCity = nil
                    }
                }
            } onHide: {
                Task {
                    if await model.setVisible(false, of: edited.city) {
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
        SelectSectionHeader(title: SL10n.screenSelectManagementCities)
        VStack(spacing: 0) {
            ForEach(model.cities, id: \.id) { city in
                SelectManagementCityRow(city: city) {
                    editingCity = EditedCity(city: city)
                } onToggleVisibility: {
                    Task { await model.setVisible(!city.visible, of: city) }
                }
                SelectDivider()
            }
            Button { isAddingCity = true } label: {
                HStack(spacing: Spacing.s12) {
                    SelectIconView(.plusCircle)
                    Text(SL10n.actionSelectAddCity)
                        .font(.select.bodyMedium)
                }
                .foregroundStyle(.select.accent)
                .padding(.vertical, Spacing.s12)
                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                .padding(.horizontal, Spacing.s16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(SelectA11yIdentifiers.addCity)
        }
        .selectCard()
        
        SelectSectionHeader(title: SL10n.screenSelectManagementLimits)
        VStack(spacing: 0) {
            SelectManagementLimitRow(title: SL10n.screenSelectManagementLimitOtpPerHour, value: $model.settings.otpPerPhonePerHour)
            SelectDivider()
            SelectManagementLimitRow(title: SL10n.screenSelectManagementLimitOtpResend, value: $model.settings.otpResendSeconds)
            SelectDivider()
            SelectManagementLimitRow(title: SL10n.screenSelectManagementLimitOtpAttempts, value: $model.settings.otpMaxInvalidAttempts)
            SelectDivider()
            SelectManagementLimitRow(title: SL10n.screenSelectManagementLimitContacts, value: $model.settings.contactsMatchDailyLimit)
        }
        .selectCard()
        
        Button(SL10n.actionSelectSave) {
            isSavingLimits = true
            Task {
                await model.saveSettings()
                isSavingLimits = false
            }
        }
        .buttonStyle(.select(isLoading: isSavingLimits, fillsWidth: true))
        .padding(.top, Spacing.s4)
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
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
        .selectKeepsKeyboard()
    }
}

/// A city with its number of groups: the pencil edits it, the eye hides or shows it.
private struct SelectManagementCityRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let city: SelectAdminCity
    let onEdit: () -> Void
    let onToggleVisibility: () -> Void
    
    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s4)) : AnyLayout(HStackLayout(spacing: Spacing.s12))
        layout {
            Text(city.name)
                .font(.select.body)
                .foregroundStyle(city.visible ? .select.textPrimary : .select.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            // The space around the icons is a part of their 44 pt.
            HStack(spacing: 0) {
                Text(SL10n.screenSelectCityGroups(city.groupCount))
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                    .frame(maxWidth: isStacked ? .infinity : nil, alignment: .leading)
                iconButton(.pencilSimple, color: .select.accent, label: SL10n.a11ySelectCityEdit(city.name), action: onEdit)
                // The icon is what the tap does, as in Figma: a shown city hides, a hidden one shows.
                iconButton(city.visible ? .eyeSlash : .eye, color: .select.textSecondary,
                           label: city.visible ? SL10n.a11ySelectCityHide(city.name) : SL10n.a11ySelectCityShow(city.name),
                           action: onToggleVisibility)
            }
            .padding(.trailing, -Spacing.s12)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, isStacked ? Spacing.s12 : 0)
        .frame(minHeight: 51)
    }
    
    private func iconButton(_ icon: SelectIcon, color: Color, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            SelectIconView(icon, size: 20)
                .foregroundStyle(color)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// A new city (Figma «Настройки платформы: добавить город» 1:4559) or a change of one (1:5547). The code, the city's ID,
/// can't change later; without one it's made from the name.
struct SelectCitySheet: View {
    let city: SelectAdminCity?
    let isWorking: Bool
    let onSave: (_ name: String, _ code: String, _ isVisible: Bool) -> Void
    let onHide: () -> Void
    let onCancel: () -> Void
    
    @State private var name: String
    @State private var code: String
    @State private var isVisible: Bool
    /// Which of the two buttons the work is for.
    @State private var isHiding = false
    
    /// `name` and `code` are what a new city starts with, for previews.
    init(city: SelectAdminCity?,
         name: String = "",
         code: String = "",
         isWorking: Bool = false,
         onSave: @escaping (String, String, Bool) -> Void,
         onHide: @escaping () -> Void = { },
         onCancel: @escaping () -> Void) {
        self.city = city
        self.isWorking = isWorking
        self.onSave = onSave
        self.onHide = onHide
        self.onCancel = onCancel
        _name = State(initialValue: city?.name ?? name)
        _code = State(initialValue: code)
        _isVisible = State(initialValue: city?.visible ?? true)
    }
    
    var body: some View {
        SelectBottomSheet(title: city == nil ? SL10n.screenSelectManagementCityNew : SL10n.screenSelectManagementCityEdit, horizontalPadding: Spacing.s16) {
            field(SL10n.screenSelectCreateGroupName) {
                SelectTextField(placeholder: SL10n.screenSelectManagementCityName, text: $name)
                    .accessibilityIdentifier(SelectA11yIdentifiers.cityName)
            }
            .padding(.top, Spacing.s4)
            if city == nil {
                field(SL10n.screenSelectManagementCityCode) {
                    SelectTextField(placeholder: SelectManagementModel.cityID(for: name), text: $code)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
            Toggle(SL10n.screenSelectManagementCityVisible, isOn: $isVisible)
                .toggleStyle(.selectSwitch)
                .font(.select.body)
                .foregroundStyle(.select.textPrimary)
                .padding(.horizontal, Spacing.s4)
                .frame(minHeight: 44)
                .padding(.top, Spacing.s4)
            VStack(spacing: Spacing.s12) {
                Button(city == nil ? SL10n.actionSelectAdd : SL10n.actionSelectSave) {
                    isHiding = false
                    onSave(name, code, isVisible)
                }
                .buttonStyle(.select(isLoading: isWorking && !isHiding, fillsWidth: true))
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityIdentifier(SelectA11yIdentifiers.citySave)
                // A hidden city has nothing to hide: the toggle shows it.
                if city?.visible == true {
                    Button(SL10n.actionSelectHideCity) {
                        isHiding = true
                        onHide()
                    }
                    .buttonStyle(.select(.dangerText, isLoading: isWorking && isHiding, fillsWidth: true))
                } else {
                    Button(SL10n.actionSelectCancel, action: onCancel)
                        .buttonStyle(.select(.secondary, fillsWidth: true))
                }
            }
            .padding(.top, Spacing.s8)
        }
    }
    
    private func field(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: Spacing.s6) {
            SelectSectionHeader(title: title)
            content()
                // The placeholder is an example, and empty without a name.
                .accessibilityLabel(title)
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
