//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// The cities of the platform, the user's own ones («Мои города») and the city the lists are filtered by
/// (Figma «Выбор города», «Чаты: мои города, редактирование»).
@MainActor @Observable
final class SelectCitiesModel {
    /// A letter section of the picker.
    struct Section: Identifiable {
        let letter: String
        let cities: [SelectCity]
        var id: String {
            letter
        }
    }
    
    static let suiteName = "io.select.city"
    
    private(set) var cities: [SelectCity]
    /// In the user's order.
    private(set) var myCityIDs: [String]
    /// `nil` for all cities.
    private(set) var selectedCityID: String?
    private(set) var hasFailed = false
    /// The first `load()` ended, well or not.
    private var hasLoaded: Bool
    
    @ObservationIgnored private let apiClient: SelectAPIClientProtocol
    @ObservationIgnored private let userDefaults: UserDefaults
    /// `nil` when the selection is only for one form, e.g. the city of a new group.
    @ObservationIgnored private let selectionKey: String?
    
    /// `cities` and `myCityIDs` are what shows before `load()`, for previews.
    init(apiClient: SelectAPIClientProtocol,
         userID: String,
         persistsSelection: Bool = true,
         userDefaults: UserDefaults = UserDefaults(suiteName: SelectCitiesModel.suiteName) ?? .standard,
         cities: [SelectCity] = [],
         myCityIDs: [String] = []) {
        self.apiClient = apiClient
        self.cities = cities
        hasLoaded = !cities.isEmpty
        self.myCityIDs = myCityIDs
        self.userDefaults = userDefaults
        selectionKey = persistsSelection ? "selectedCity.\(userID)" : nil
        selectedCityID = selectionKey.flatMap(userDefaults.string)
    }
    
    var selectedCityName: String {
        selectedCityID.flatMap(city) ?? SL10n.screenSelectCityAll
    }
    
    /// The chosen city, `nil` for all cities and while its name isn't known: a list never hides anything without saying why.
    var filterCityID: String? {
        selectedCityID.flatMap { city($0) == nil ? nil : $0 }
    }
    
    /// `false` while the chosen city may still turn out to be gone: a list waits instead of loading twice.
    var isFilterReady: Bool {
        selectedCityID == nil || hasLoaded
    }
    
    /// Whether the chosen city has no groups at all, joined or not.
    var isFilterCityEmpty: Bool {
        cities.first { $0.id == filterCityID }?.groupCount == 0
    }
    
    var totalGroupCount: Int {
        cities.reduce(0) { $0 + $1.groupCount }
    }
    
    var myCities: [SelectCity] {
        myCityIDs.compactMap { id in cities.first { $0.id == id } }
    }
    
    /// The names by ID, for the lists that only know a group's `cityID`.
    var names: [String: String] {
        Dictionary(cities.map { ($0.id, $0.name) }) { first, _ in first }
    }
    
    func city(_ id: String) -> String? {
        cities.first { $0.id == id }?.name
    }
    
    func load() async {
        // «Чаты» and «Группы» share the chosen city, each with its own model.
        if let selectionKey {
            selectedCityID = userDefaults.string(forKey: selectionKey)
        }
        async let cities = apiClient.cities()
        async let myCities = apiClient.myCities()
        switch await (cities, myCities) {
        case let (.success(cities), .success(myCityIDs)):
            self.cities = cities
            self.myCityIDs = myCityIDs
            hasFailed = false
        case let (.failure(error), _), let (_, .failure(error)):
            MXLog.error("Failed loading the cities: \(error)")
            hasFailed = true
        }
        hasLoaded = true
    }
    
    func select(_ cityID: String?) {
        selectedCityID = cityID
        if let selectionKey {
            userDefaults.set(cityID, forKey: selectionKey)
        }
    }
    
    /// The cities matching `query`, by first letter.
    func sections(matching query: String) -> [Section] {
        let query = query.trimmingCharacters(in: .whitespaces)
        let matching = cities
            .filter { query.isEmpty || $0.name.localizedStandardContains(query) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        let letters = Dictionary(grouping: matching) { String($0.name.prefix(1)).uppercased() }
        return letters.keys.sorted().map { Section(letter: $0, cities: letters[$0] ?? []) }
    }
    
    func isMine(_ cityID: String) -> Bool {
        myCityIDs.contains(cityID)
    }
    
    func toggleMine(_ cityID: String) async {
        var cityIDs = myCityIDs
        if let index = cityIDs.firstIndex(of: cityID) {
            cityIDs.remove(at: index)
        } else {
            cityIDs.append(cityID)
        }
        await saveMyCities(cityIDs)
    }
    
    func moveMyCities(from source: IndexSet, to destination: Int) async {
        var cityIDs = myCityIDs
        cityIDs.move(fromOffsets: source, toOffset: destination)
        await saveMyCities(cityIDs)
    }
    
    /// Shows the change at once, and the server's list when it answers.
    private func saveMyCities(_ cityIDs: [String]) async {
        let previous = myCityIDs
        myCityIDs = cityIDs
        switch await apiClient.setMyCities(cityIDs) {
        case .success(let saved):
            myCityIDs = saved
        case .failure(let error):
            MXLog.error("Failed saving my cities: \(error)")
            myCityIDs = previous
        }
    }
}
