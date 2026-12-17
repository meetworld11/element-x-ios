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
    
    private struct EditedCity: Identifiable {
        let city: SelectAdminCity
        var id: String {
            city.id
        }
    }
    
    var body: some View {
        SelectNestedScreen(parentTitle: SL10n.screenSelectTabManagement, title: SL10n.screenSelectManagementSettings) {
            SelectSectionHeader(title: SL10n.screenSelectManagementCities)
                .padding(.top, Spacing.s4)
            VStack(spacing: 0) {
                ForEach(model.cities, id: \.id) { city in
                    cityRow(city)
                    SelectDivider()
                }
                Button { isAddingCity = true } label: {
                    HStack(spacing: Spacing.s12) {
                        SelectIconView(.plusCircle)
                        Text(SL10n.actionSelectAddCity)
                            .font(.select.body)
                    }
                    .foregroundStyle(.select.accent)
                    .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                    .padding(.horizontal, Spacing.s16)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(SelectA11yIdentifiers.addCity)
            }
            .selectCard()
            
            SelectSectionHeader(title: SL10n.screenSelectManagementLimits)
                .padding(.top, Spacing.s8)
            VStack(spacing: 0) {
                limit(SL10n.screenSelectManagementLimitOtpPerHour, value: $model.settings.otpPerPhonePerHour)
                SelectDivider()
                limit(SL10n.screenSelectManagementLimitOtpResend, value: $model.settings.otpResendSeconds)
                SelectDivider()
                limit(SL10n.screenSelectManagementLimitOtpAttempts, value: $model.settings.otpMaxInvalidAttempts)
                SelectDivider()
                limit(SL10n.screenSelectManagementLimitContacts, value: $model.settings.contactsMatchDailyLimit)
            }
            .selectCard()
            
            Button(SL10n.actionSelectSave) { Task { await model.saveSettings() } }
                .buttonStyle(.select(fillsWidth: true))
                .padding(.top, Spacing.s4)
        }
        .task { await model.loadSettings() }
        .selectBottomSheet(isPresented: $isAddingCity) {
            SelectCitySheet(city: nil) { name, code, isVisible in
                isAddingCity = false
                Task { await model.addCity(name: name, code: code, visible: isVisible) }
            } onCancel: {
                isAddingCity = false
            }
        }
        .selectBottomSheet(item: $editingCity) { edited in
            SelectCitySheet(city: edited.city) { name, _, isVisible in
                editingCity = nil
                Task { await model.updateCity(edited.city, name: name, visible: isVisible) }
            } onCancel: {
                editingCity = nil
            }
        }
    }
    
    private func cityRow(_ city: SelectAdminCity) -> some View {
        HStack(spacing: Spacing.s12) {
            Text(city.name)
                .font(.select.body)
                .foregroundStyle(city.visible ? .select.textPrimary : .select.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(SL10n.screenSelectCityGroups(city.groupCount))
                .font(.select.bodySecondary)
                .foregroundStyle(.select.textSecondary)
            iconButton(.pencilSimple, color: .select.accent, label: SL10n.a11ySelectCityEdit(city.name)) {
                editingCity = EditedCity(city: city)
            }
            // The icon is what the tap does, as in Figma: a shown city hides, a hidden one shows.
            iconButton(city.visible ? .eyeSlash : .eye, color: .select.textSecondary,
                       label: city.visible ? SL10n.a11ySelectCityHide(city.name) : SL10n.a11ySelectCityShow(city.name)) {
                Task { await model.setVisible(!city.visible, of: city) }
            }
        }
        .padding(.horizontal, Spacing.s16)
        .frame(minHeight: 52)
    }
    
    private func iconButton(_ icon: SelectIcon, color: Color, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            SelectIconView(icon, size: 20)
                .foregroundStyle(color)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
    
    private func limit(_ title: String, value: Binding<Int?>) -> some View {
        HStack(spacing: Spacing.s8) {
            Text(title)
                .foregroundStyle(.select.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            TextField(title, value: value, format: .number, prompt: Text(verbatim: "—"))
                .foregroundStyle(.select.textSecondary)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 80)
        }
        .font(.select.body)
        .padding(.horizontal, Spacing.s16)
        .padding(.vertical, Spacing.s12)
        .frame(minHeight: 52)
    }
}

/// A new city or a change of one (Figma «Настройки платформы: добавить город» 1:4559). The code, the city's ID, can't
/// change later; without one it's made from the name.
struct SelectCitySheet: View {
    let city: SelectAdminCity?
    let onSave: (_ name: String, _ code: String, _ isVisible: Bool) -> Void
    let onCancel: () -> Void
    
    @State private var name: String
    @State private var code = ""
    @State private var isVisible: Bool
    
    init(city: SelectAdminCity?, onSave: @escaping (String, String, Bool) -> Void, onCancel: @escaping () -> Void) {
        self.city = city
        self.onSave = onSave
        self.onCancel = onCancel
        _name = State(initialValue: city?.name ?? "")
        _isVisible = State(initialValue: city?.visible ?? true)
    }
    
    var body: some View {
        SelectBottomSheet(title: city == nil ? SL10n.screenSelectManagementCityNew : SL10n.screenSelectManagementCityEdit) {
            field(SL10n.screenSelectCreateGroupName) {
                SelectTextField(placeholder: SL10n.screenSelectManagementCityName, text: $name)
                    .accessibilityIdentifier(SelectA11yIdentifiers.cityName)
            }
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
            VStack(spacing: Spacing.s12) {
                Button(city == nil ? SL10n.actionSelectAdd : SL10n.actionSelectSave) { onSave(name, code, isVisible) }
                    .buttonStyle(.select(fillsWidth: true))
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier(SelectA11yIdentifiers.citySave)
                Button(SL10n.actionSelectCancel, action: onCancel)
                    .buttonStyle(.select(.secondary, fillsWidth: true))
            }
        }
    }
    
    private func field(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: Spacing.s4) {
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
        SelectCitySheet(city: nil, onSave: { _, _, _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("New city")
        SelectCitySheet(city: SelectManagementFrames.cities[0], onSave: { _, _, _ in }, onCancel: { })
            .previewLayout(.sizeThatFits)
            .previewDisplayName("Edit city")
    }
}
