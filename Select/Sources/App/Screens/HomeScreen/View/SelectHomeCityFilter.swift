//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The city of the chat list (Figma «Список чатов» 1:191): the chosen city, «Мои города» and a tab for each of them
/// with the number of its groups.
struct SelectHomeCityFilter: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorScheme) private var colorScheme
    let cities: SelectCitiesModel
    /// Off while there are no chats at all (Figma 1:3528).
    var showsTabs = true
    let onPickCity: () -> Void
    let onEditMyCities: () -> Void
    
    var body: some View {
        VStack(spacing: Spacing.s12) {
            picker
            if showsTabs, !cities.myCities.isEmpty {
                tabs
            }
        }
    }
    
    private var picker: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s8)) : AnyLayout(HStackLayout(spacing: Spacing.s8))
        return layout {
            Button(action: onPickCity) {
                HStack(spacing: Spacing.s6) {
                    Text(cities.selectedCityName)
                        .font(.select.bodySecondaryEmphasis)
                    SelectIconView(.caretDown, size: 16)
                }
                .foregroundStyle(.select.textPrimary)
                .padding(.horizontal, Spacing.s12)
                .frame(minHeight: 40)
                // In the dark theme the frame has the colour of the cards (Figma 1:332).
                .background(colorScheme == .dark ? Color.select.bgCard : Color.select.bgSecondary, in: Capsule(style: .circular))
                .contentShape(Capsule(style: .circular))
            }
            .accessibilityLabel(SL10n.screenSelectCityTitle)
            .accessibilityValue(cities.selectedCityName)
            
            Button(action: onEditMyCities) {
                Text(SL10n.screenSelectCityMine)
                    .font(.select.captionMedium)
                    .foregroundStyle(.select.textSecondary)
                    .frame(minHeight: 40)
                    .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.s16)
    }
    
    private var tabs: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal) {
                    HStack(spacing: Spacing.s20) {
                        ForEach(cities.myCities, id: \.id, content: tab)
                    }
                    .padding(.horizontal, Spacing.s16)
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                .onChange(of: cities.filterCityID, initial: true) { _, cityID in
                    if let cityID {
                        proxy.scrollTo(cityID)
                    }
                }
            }
            SelectDivider()
        }
    }
    
    private func tab(_ city: SelectCity) -> some View {
        let isSelected = city.id == cities.filterCityID
        return Button { cities.select(city.id) } label: {
            HStack(spacing: Spacing.s6) {
                Text(city.name)
                    .font(isSelected ? .select.bodySecondaryEmphasis : .select.bodySecondaryMedium)
                    .foregroundStyle(isSelected ? .select.textPrimary : .select.textSecondary)
                if city.groupCount > 0 {
                    Text(city.groupCount.formatted())
                        .font(isSelected ? .select.captionEmphasis : .select.captionMedium)
                        .foregroundStyle(.select.accent)
                }
            }
            .frame(minHeight: 44)
            .overlay(alignment: .bottom) {
                if isSelected {
                    Capsule(style: .circular)
                        .fill(.select.accent)
                        .frame(height: 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(city.name)
        .accessibilityValue(city.groupCount == 0 ? SL10n.screenSelectCityNoGroups : SL10n.screenSelectCityGroups(city.groupCount))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
