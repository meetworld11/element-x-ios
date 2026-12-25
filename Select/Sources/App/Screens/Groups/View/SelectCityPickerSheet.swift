//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// Picks the city the lists show: all cities, the user's own ones, then every city by letter with the index on the
/// right. The star adds a city to «Мои города» or takes it out.
struct SelectCityPickerSheet: View {
    /// Of «Мои города» too: one opens from the other.
    static let height = SelectSheetHeight.fraction(0.83)
    
    @Environment(\.dismiss) private var dismiss
    let model: SelectCitiesModel
    @State private var query = ""
    @State private var isEditingMyCities = false
    /// The letter under the finger sliding along the index.
    @State private var draggedLetter: String?
    
    var body: some View {
        VStack(spacing: 0) {
            SelectCitySheetHeader(title: SL10n.screenSelectCityTitle) {
                Button { dismiss() } label: {
                    SelectIconView(.x, size: 22)
                        .foregroundStyle(.select.accent)
                        .contentShape(Rectangle().inset(by: -Spacing.s12))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(SL10n.actionSelectDone)
            }
            SelectSearchField(prompt: SL10n.screenSelectCitySearch, text: $query, fill: .select.bgCard)
                .padding(.horizontal, Spacing.s16)
                .padding(.bottom, Spacing.s8)
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: Spacing.s16) {
                        if query.isEmpty {
                            allCitiesRow
                            myCities
                        }
                        ForEach(sections) { section in
                            VStack(spacing: Spacing.s8) {
                                SelectSectionHeader(title: section.letter)
                                card(section.cities)
                            }
                            .id(section.letter)
                        }
                    }
                    .padding(.leading, Spacing.s16)
                    // The index takes the space on the right.
                    .padding(.trailing, query.isEmpty ? Spacing.s24 : Spacing.s16)
                    .padding(.vertical, Spacing.s8)
                }
                .scrollDismissesKeyboard(.interactively)
                .overlay(alignment: .trailing) {
                    if query.isEmpty {
                        letterIndex(proxy)
                    }
                }
            }
        }
        .background(Color.select.bgGrouped)
        .selectSheet(isPresented: $isEditingMyCities, height: Self.height, background: .select.bgGrouped) {
            SelectMyCitiesSheet(model: model) { isEditingMyCities = false }
        }
        .task { await model.load() }
    }
    
    private var sections: [SelectCitiesModel.Section] {
        model.sections(matching: query)
    }
    
    private var allCitiesRow: some View {
        Button {
            model.select(nil)
            dismiss()
        } label: {
            SelectCityRowLabel(name: SL10n.screenSelectCityAll,
                               detail: SL10n.screenSelectCityGroups(model.totalGroupCount),
                               isSelected: model.selectedCityID == nil)
                .padding(.horizontal, Spacing.s16)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .selectCard()
    }
    
    @ViewBuilder
    private var myCities: some View {
        if !model.myCities.isEmpty {
            VStack(spacing: Spacing.s8) {
                HStack(spacing: Spacing.s8) {
                    SelectSectionHeader(title: SL10n.screenSelectCityMine)
                    SelectHeaderButton(title: SL10n.actionSelectEdit, font: .select.bodySecondaryEmphasis) { isEditingMyCities = true }
                        .buttonStyle(.plain)
                        .padding(.trailing, Spacing.s16)
                }
                card(model.myCities)
            }
        }
    }
    
    private func card(_ cities: [SelectCity]) -> some View {
        SelectCardRows(data: cities, id: \.id, row: row)
    }
    
    private func row(_ city: SelectCity) -> some View {
        HStack(spacing: Spacing.s12) {
            Button {
                model.select(city.id)
                dismiss()
            } label: {
                SelectCityRowLabel(name: city.name,
                                   detail: city.groupCount.formatted(),
                                   detailLabel: SL10n.screenSelectCityGroups(city.groupCount),
                                   isSelected: model.selectedCityID == city.id)
            }
            .buttonStyle(.plain)
            SelectCityStar(isMine: model.isMine(city.id), name: city.name) {
                model.toggleMine(city.id)
            }
        }
        .padding(.horizontal, Spacing.s16)
    }
    
    private static let indexLetterHeight: CGFloat = 22
    
    /// Jumps to a letter, by a tap or sliding along. VoiceOver has the section headers for that.
    private func letterIndex(_ proxy: ScrollViewProxy) -> some View {
        VStack(spacing: 0) {
            ForEach(sections) { section in
                Button(section.letter) { proxy.scrollTo(section.letter, anchor: .top) }
                    .font(.select.captionEmphasis)
                    .foregroundStyle(.select.accent)
                    .frame(width: 20, height: Self.indexLetterHeight)
                    .contentShape(Rectangle())
                    .buttonStyle(.plain)
            }
        }
        .dynamicTypeSize(.large)
        .contentShape(Rectangle())
        // Starts before the sheet's own swipe down.
        .highPriorityGesture(DragGesture(minimumDistance: 5)
            .onChanged { value in
                // Past the ends the first or the last letter stays.
                let index = min(max(Int(value.location.y / Self.indexLetterHeight), 0), sections.count - 1)
                guard sections.indices.contains(index), sections[index].letter != draggedLetter else { return }
                draggedLetter = sections[index].letter
                proxy.scrollTo(sections[index].letter, anchor: .top)
            }
            .onEnded { _ in draggedLetter = nil })
        .sensoryFeedback(.selection, trigger: draggedLetter) { _, letter in letter != nil }
        .accessibilityHidden(true)
    }
}

/// The same handle and centred title over both city sheets, with the button that closes the sheet.
private struct SelectCitySheetHeader<CloseButton: View>: View {
    let title: String
    @ViewBuilder let closeButton: CloseButton
    
    var body: some View {
        VStack(spacing: Spacing.s16) {
            Capsule(style: .circular)
                .fill(.select.borderDivider)
                .frame(width: 40, height: 6)
                .accessibilityHidden(true)
            Text(title)
                .font(.select.bodyEmphasis)
                .foregroundStyle(.select.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, minHeight: 28)
                .overlay(alignment: .trailing) { closeButton }
                // As the system's bars: the title and the button share one line.
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
        .padding(.horizontal, Spacing.s16)
        .padding(.top, Spacing.s8)
        .padding(.bottom, Spacing.s16)
    }
}

/// Orders the user's cities and takes them out, as the system's editing mode.
struct SelectMyCitiesSheet: View {
    @Environment(\.dismiss) private var dismiss
    let model: SelectCitiesModel
    /// Shows all the cities, where the star adds one.
    let onAddCity: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            SelectCitySheetHeader(title: SL10n.screenSelectCityMine) {
                SelectHeaderButton(title: SL10n.actionSelectDone, font: .select.bodyEmphasis) { dismiss() }
            }
            List {
                Section {
                    ForEach(model.myCities, id: \.id, content: row)
                        .onMove { source, destination in
                            model.moveMyCities(from: source, to: destination)
                        }
                }
                Section {
                    addRow
                }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(Spacing.s16)
            .contentMargins(.top, 0, for: .scrollContent)
            .contentMargins(.horizontal, Spacing.s16, for: .scrollContent)
            .scrollContentBackground(.hidden)
            // Shows the handles; a row leaves the list by its own button, at one tap.
            .environment(\.editMode, .constant(.active))
        }
        .background(Color.select.bgGrouped)
    }
    
    private func row(_ city: SelectCity) -> some View {
        HStack(spacing: Spacing.s2) {
            Button {
                model.toggleMine(city.id)
            } label: {
                SelectIconView(.minus, size: 14)
                    .foregroundStyle(.select.textOnAccent)
                    .frame(width: 24, height: 24)
                    .background(.select.danger, in: Circle())
                    .dynamicTypeSize(.large)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(SL10n.a11ySelectCityRemoveMine(city.name))
            VStack(alignment: .leading, spacing: 0) {
                Text(city.name)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
                Text(city.groupCount == 0 ? SL10n.screenSelectCityNoGroups : SL10n.screenSelectCityGroups(city.groupCount))
                    .font(.select.caption)
                    .foregroundStyle(.select.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
        .frame(minHeight: 56)
        // The tap area of the minus is wider than its circle.
        .cityListRow(leading: Spacing.s6)
    }
    
    private var addRow: some View {
        Button(action: onAddCity) {
            Text(SL10n.actionSelectAddCity)
                .font(.select.bodyEmphasis)
                .foregroundStyle(.select.accent)
                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .cityListRow(leading: Spacing.s16)
    }
}

private struct SelectCityRowLabel: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let name: String
    let detail: String
    /// What VoiceOver says for a bare number.
    var detailLabel: String?
    let isSelected: Bool
    
    var body: some View {
        // At the accessibility sizes the number goes under the name, which would break in half a line.
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
        HStack(spacing: Spacing.s8) {
            layout {
                Text(name)
                    .font(.select.body)
                    .foregroundStyle(.select.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(detail)
                    .font(.select.bodySecondary)
                    .foregroundStyle(.select.textSecondary)
                    .accessibilityLabel(detailLabel ?? detail)
            }
            if isSelected {
                SelectIconView(.check, size: 20)
                    .foregroundStyle(.select.accent)
            }
        }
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

private extension View {
    func cityListRow(leading: CGFloat) -> some View {
        listRowInsets(EdgeInsets(top: 0, leading: leading, bottom: 0, trailing: Spacing.s16))
            .listRowBackground(Color.select.bgCard)
            .listRowSeparatorTint(.select.borderDivider)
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
