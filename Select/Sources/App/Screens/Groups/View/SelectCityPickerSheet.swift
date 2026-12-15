//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Picks the city the lists show (Figma «Выбор города»): all cities, the user's own ones, then every city by letter.
/// The star adds a city to «Мои города» or takes it out.
struct SelectCityPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let model: SelectCitiesModel
    @State private var query = ""
    @State private var isEditingMyCities = false
    
    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty {
                    allCitiesRow
                    if !model.myCities.isEmpty {
                        Section {
                            ForEach(model.myCities, id: \.id, content: row)
                        } header: {
                            HStack(spacing: Spacing.s8) {
                                Text(SL10n.screenSelectCityMine)
                                Spacer()
                                Button(SL10n.actionSelectEdit) { isEditingMyCities = true }
                                    .font(.select.caption)
                            }
                        }
                    }
                }
                ForEach(model.sections(matching: query)) { section in
                    Section(section.letter) {
                        ForEach(section.cities, id: \.id, content: row)
                    }
                }
            }
            .listStyle(.plain)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: SL10n.screenSelectCitySearch)
            .navigationTitle(SL10n.screenSelectCityTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(SL10n.actionSelectDone) { dismiss() }
                }
            }
            .sheet(isPresented: $isEditingMyCities) {
                SelectMyCitiesSheet(model: model)
            }
        }
        .task { await model.load() }
    }
    
    private var allCitiesRow: some View {
        Button {
            model.select(nil)
            dismiss()
        } label: {
            HStack(spacing: Spacing.s8) {
                Text(SL10n.screenSelectCityAll)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
                Spacer()
                Text(model.totalGroupCount, format: .number)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                if model.selectedCityID == nil {
                    SelectIconView(.check, size: 20)
                        .foregroundStyle(.select.accent)
                }
            }
        }
    }
    
    private func row(_ city: SelectCity) -> some View {
        HStack(spacing: Spacing.s12) {
            Button {
                Task { await model.toggleMine(city.id) }
            } label: {
                Image(systemName: model.isMine(city.id) ? "star.fill" : "star")
                    .foregroundStyle(model.isMine(city.id) ? Color.select.badgeAdmin : Color.select.textSecondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(model.isMine(city.id) ? SL10n.a11ySelectCityRemoveMine(city.name) : SL10n.a11ySelectCityAddMine(city.name))
            
            Button {
                model.select(city.id)
                dismiss()
            } label: {
                HStack(spacing: Spacing.s8) {
                    Text(city.name)
                        .font(.select.body)
                        .foregroundStyle(.select.textPrimary)
                    Spacer()
                    Text(SL10n.screenSelectCityGroups(city.groupCount))
                        .font(.select.bodySecondary)
                        .foregroundStyle(.select.textSecondary)
                    if model.selectedCityID == city.id {
                        SelectIconView(.check, size: 20)
                            .foregroundStyle(.select.accent)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }
}

/// Orders the user's cities and takes them out (Figma «Чаты: мои города, редактирование»).
struct SelectMyCitiesSheet: View {
    @Environment(\.dismiss) private var dismiss
    let model: SelectCitiesModel
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(model.myCities, id: \.id) { city in
                    VStack(alignment: .leading, spacing: Spacing.s4) {
                        Text(city.name)
                            .font(.select.bodyEmphasis)
                        Text(SL10n.screenSelectCityGroups(city.groupCount))
                            .font(.select.caption)
                            .foregroundStyle(.select.textSecondary)
                    }
                }
                .onDelete { offsets in
                    let cityIDs = offsets.map { model.myCities[$0].id }
                    Task {
                        for cityID in cityIDs {
                            await model.toggleMine(cityID)
                        }
                    }
                }
                .onMove { source, destination in
                    Task { await model.moveMyCities(from: source, to: destination) }
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle(SL10n.screenSelectCityMine)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(SL10n.actionSelectDone) { dismiss() }
                }
            }
        }
    }
}

// MARK: - Previews

struct SelectCityPickerSheet_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectCityPickerSheet(model: SelectCitiesModel(apiClient: SelectAPIClientMock(.existingUser), userID: "@alice:select.test",
                                                       userDefaults: UserDefaults(suiteName: "previews") ?? .standard))
    }
}
