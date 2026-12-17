//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Picks the city the lists show (Figma «Выбор города» 1:456): all cities, the user's own ones, then every city
/// by letter with the index on the right. The star adds a city to «Мои города» or takes it out.
struct SelectCityPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let model: SelectCitiesModel
    @State private var query = ""
    @State private var isEditingMyCities = false
    
    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        if query.isEmpty {
                            allCitiesRow
                            myCities
                        }
                        ForEach(sections) { section in
                            SelectCityListHeader(title: section.letter)
                                .id(section.letter)
                            ForEach(section.cities, id: \.id, content: row)
                        }
                    }
                    .padding(.trailing, Spacing.s32)
                    .padding(.bottom, Spacing.s16)
                }
                .overlay(alignment: .trailing) {
                    if query.isEmpty {
                        letterIndex(proxy)
                    }
                }
            }
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .sheet(isPresented: $isEditingMyCities) {
            SelectMyCitiesSheet(model: model) { isEditingMyCities = false }
        }
        .presentationDetents([.fraction(0.8), .large])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(Radius.sheet)
        .task { await model.load() }
    }
    
    private var sections: [SelectCitiesModel.Section] {
        model.sections(matching: query)
    }
    
    private var header: some View {
        VStack(spacing: Spacing.s8) {
            SelectCitySheetHandle()
            HStack(spacing: Spacing.s12) {
                Text(SL10n.screenSelectCityTitle)
                    .font(.select.titleSection)
                    .foregroundStyle(.select.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                SelectHeaderButton(title: SL10n.actionSelectDone) { dismiss() }
            }
            .frame(minHeight: 44)
            .padding(.horizontal, Spacing.s4)
            .padding(.top, Spacing.s4)
            SelectSearchField(prompt: SL10n.screenSelectCitySearch, text: $query)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.bottom, Spacing.s8)
    }
    
    private var allCitiesRow: some View {
        Button {
            model.select(nil)
            dismiss()
        } label: {
            SelectCityRowLabel(name: SL10n.screenSelectCityAll,
                               detail: model.totalGroupCount.formatted(),
                               isEmphasised: true,
                               isSelected: model.selectedCityID == nil)
                .padding(.leading, Spacing.s20)
                .cityRowDivider()
        }
        .buttonStyle(.plain)
    }
    
    @ViewBuilder
    private var myCities: some View {
        if !model.myCities.isEmpty {
            SelectCityListHeader(title: SL10n.screenSelectCityMine) {
                Button(SL10n.actionSelectEdit) { isEditingMyCities = true }
                    .font(.select.caption)
                    .foregroundStyle(.select.accent)
                    .buttonStyle(.plain)
            }
            ForEach(model.myCities, id: \.mineID, content: row)
        }
    }
    
    private func row(_ city: SelectCity) -> some View {
        HStack(spacing: Spacing.s12) {
            SelectCityStar(isMine: model.isMine(city.id), name: city.name) {
                Task { await model.toggleMine(city.id) }
            }
            Button {
                model.select(city.id)
                dismiss()
            } label: {
                SelectCityRowLabel(name: city.name, detail: SL10n.screenSelectCityGroups(city.groupCount), isSelected: model.selectedCityID == city.id)
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, Spacing.s20)
        .cityRowDivider()
    }
    
    /// Jumps to a letter. VoiceOver has the section headers for that.
    private func letterIndex(_ proxy: ScrollViewProxy) -> some View {
        VStack(spacing: 0) {
            ForEach(sections) { section in
                Button(section.letter) { proxy.scrollTo(section.letter, anchor: .top) }
                    .font(.select.captionEmphasis)
                    .foregroundStyle(.select.accent)
                    .frame(width: 20, height: 22)
                    .contentShape(Rectangle())
                    .buttonStyle(.plain)
            }
        }
        .dynamicTypeSize(.large)
        .accessibilityHidden(true)
    }
}

/// The handle of the city sheets, as in `SelectBottomSheet`.
private struct SelectCitySheetHandle: View {
    var body: some View {
        Capsule(style: .circular)
            .fill(.select.borderDivider)
            .frame(width: 40, height: 6)
            .padding(.top, Spacing.s8)
            .accessibilityHidden(true)
    }
}

/// Orders the user's cities and takes them out (Figma «Чаты: мои города, редактирование» 1:4963).
struct SelectMyCitiesSheet: View {
    @Environment(\.dismiss) private var dismiss
    let model: SelectCitiesModel
    /// Shows all the cities, where the star adds one.
    let onAddCity: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            SelectCitySheetHandle()
            header
            List {
                ForEach(model.myCities, id: \.id, content: row)
                    .onMove { source, destination in
                        Task { await model.moveMyCities(from: source, to: destination) }
                    }
                addRow
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            // Shows the handles; a row leaves the list by its own button, as in Figma.
            .environment(\.editMode, .constant(.active))
        }
        .background(Color.select.bgScreen.ignoresSafeArea())
        .presentationDetents([.fraction(0.87), .large])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(Radius.sheet)
    }
    
    private var header: some View {
        Text(SL10n.screenSelectCityMine)
            .font(.select.bodyEmphasis)
            .foregroundStyle(.select.textPrimary)
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity, minHeight: 44)
            .overlay(alignment: .trailing) {
                SelectHeaderButton(title: SL10n.actionSelectDone, font: .select.bodyEmphasis) { dismiss() }
            }
            // As the system's bars: the title and the button share one line.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .padding(.horizontal, Spacing.s24)
            .padding(.top, Spacing.s12)
            .padding(.bottom, Spacing.s8)
    }
    
    private func row(_ city: SelectCity) -> some View {
        HStack(spacing: Spacing.s12) {
            Image(systemName: "star.fill")
                .foregroundStyle(.select.badgeAdmin)
                .frame(width: 44)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(city.name)
                    .font(.select.bodyEmphasis)
                    .foregroundStyle(.select.textPrimary)
                Text(city.groupCount == 0 ? SL10n.screenSelectCityNoGroups : SL10n.screenSelectCityGroups(city.groupCount))
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            Button {
                Task { await model.toggleMine(city.id) }
            } label: {
                SelectIconView(.minus, size: 14)
                    .foregroundStyle(.select.textOnAccent)
                    .frame(width: 21, height: 21)
                    .background(.select.danger, in: Circle())
                    .dynamicTypeSize(.large)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(SL10n.a11ySelectCityRemoveMine(city.name))
        }
        .frame(minHeight: 64)
        .cityListRow()
    }
    
    private var addRow: some View {
        Button(action: onAddCity) {
            HStack(spacing: Spacing.s12) {
                SelectIconView(.plusCircle)
                    .frame(width: 44)
                Text(SL10n.actionSelectAddCity)
                    .font(.select.bodyMedium)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundStyle(.select.accent)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .cityListRow(showsDivider: false)
        .moveDisabled(true)
    }
}

/// A caption over a group of cities.
private struct SelectCityListHeader<Accessory: View>: View {
    let title: String
    @ViewBuilder var accessory: Accessory
    
    var body: some View {
        HStack(spacing: Spacing.s8) {
            Text(title)
                .font(.select.captionMedium)
                .foregroundStyle(.select.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            accessory
        }
        .padding(.leading, Spacing.s20)
        .padding(.top, Spacing.s16)
        .padding(.bottom, Spacing.s4)
    }
}

private extension SelectCityListHeader where Accessory == EmptyView {
    init(title: String) {
        self.init(title: title) { EmptyView() }
    }
}

private struct SelectCityRowLabel: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let name: String
    let detail: String
    var isEmphasised = false
    let isSelected: Bool
    
    var body: some View {
        // At the accessibility sizes the number goes under the name, which would break in half a line.
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
        HStack(spacing: Spacing.s8) {
            layout {
                Text(name)
                    .font(isEmphasised ? .select.bodyMedium : .select.body)
                    .foregroundStyle(.select.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(detail)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
            }
            if isSelected {
                SelectIconView(.check, size: 20)
                    .foregroundStyle(.select.accent)
            }
        }
        .padding(.trailing, Spacing.s20)
        .padding(.vertical, isStacked ? Spacing.s4 : 0)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct SelectCityStar: View {
    let isMine: Bool
    let name: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Image(systemName: isMine ? "star.fill" : "star")
                .foregroundStyle(isMine ? Color.select.badgeAdmin : Color.select.textSecondary)
                .frame(minWidth: 20, minHeight: 44)
                .contentShape(Rectangle().inset(by: -Spacing.s12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isMine ? SL10n.a11ySelectCityRemoveMine(name) : SL10n.a11ySelectCityAddMine(name))
    }
}

private extension SelectCity {
    /// Apart from the same city's row in its letter section: the lazy stack drops rows with a repeated ID.
    var mineID: String {
        "mine-\(id)"
    }
}

private extension View {
    func cityRowDivider() -> some View {
        overlay(alignment: .bottom) { SelectDivider() }
    }
    
    /// The divider is in the background: it goes from edge to edge, under the reorder handle too.
    func cityListRow(showsDivider: Bool = true) -> some View {
        listRowInsets(EdgeInsets(top: 0, leading: Spacing.s16, bottom: 0, trailing: Spacing.s32))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.select.bgScreen.overlay(alignment: .bottom) {
                if showsDivider {
                    SelectDivider()
                }
            })
    }
}

// MARK: - Previews

struct SelectCityPickerSheet_Previews: PreviewProvider, TestablePreview {
    static let allCities = model(cities: SelectGroupFixtures.figmaCities + [SelectCity(id: "amsterdam", name: "Амстердам", groupCount: 2)],
                                 myCityIDs: ["moscow", "spb", "london"])
    static let myCities = model(cities: [SelectCity(id: "moscow", name: "Москва", groupCount: 12),
                                         SelectCity(id: "spb", name: "Петербург", groupCount: 7),
                                         SelectCity(id: "london", name: "Лондон", groupCount: 5),
                                         SelectCity(id: "dubai", name: "Дубай", groupCount: 0)],
                                myCityIDs: ["moscow", "spb", "london", "dubai"])
    
    static var previews: some View {
        SelectCityPickerSheet(model: allCities)
            .previewDisplayName("Cities")
        SelectMyCitiesSheet(model: myCities) { }
            .previewDisplayName("My cities")
    }
    
    static func model(cities: [SelectCity], myCityIDs: [String]) -> SelectCitiesModel {
        let apiClient = SelectAPIClientMock(.existingUser)
        apiClient.citiesReturnValue = .success(cities)
        apiClient.myCitiesReturnValue = .success(myCityIDs)
        return SelectCitiesModel(apiClient: apiClient, userID: "@alice:select.test", persistsSelection: false, cities: cities, myCityIDs: myCityIDs)
    }
}
