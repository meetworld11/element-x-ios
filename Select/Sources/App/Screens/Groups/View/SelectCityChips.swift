//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import SwiftUI

/// The city of the chats and of the catalogue: all of them, the user's own ones and «Ещё» with the whole list.
struct SelectCityChips: View {
    private enum Choice: Hashable {
        case all
        case city(String)
        /// Never chosen: it opens the picker.
        case more
    }
    
    let cities: SelectCitiesModel
    var showsCounts = false
    var moreIdentifier = ""
    let onPickCity: () -> Void
    
    var body: some View {
        SelectChips(chips: chips, selection: selection)
    }
    
    private var chips: [SelectChips<Choice>.Chip] {
        var chips = [SelectChips<Choice>.Chip(value: .all, title: SL10n.screenSelectCityFilterAll)]
        chips += shownCities.map { city in
            SelectChips<Choice>.Chip(value: .city(city.id), title: city.name, count: showsCounts && city.groupCount > 0 ? city.groupCount : nil)
        }
        chips.append(SelectChips<Choice>.Chip(value: .more, title: SL10n.actionSelectMore, accessibilityIdentifier: moreIdentifier))
        return chips
    }
    
    /// The user's own ones and the chosen one: a list never hides anything without saying why.
    private var shownCities: [SelectCity] {
        cities.myCities + cities.cities.filter { $0.id == cities.filterCityID && !cities.isMine($0.id) }
    }
    
    private var selection: Binding<Choice> {
        Binding { cities.filterCityID.map(Choice.city) ?? .all } set: { choice in
            switch choice {
            case .all: cities.select(nil)
            case .city(let cityID): cities.select(cityID)
            case .more: onPickCity()
            }
        }
    }
}

// MARK: - Previews

struct SelectCityChips_Previews: PreviewProvider, TestablePreview {
    static var previews: some View {
        SelectCityChips(cities: SelectGroupFixtures.citiesModel(apiClient: SelectAPIClientMock(.existingUser), selectedCityID: "dubai"), showsCounts: true) { }
            .frame(width: 402)
            .background(Color.select.bgScreen)
            .previewLayout(.sizeThatFits)
    }
}
