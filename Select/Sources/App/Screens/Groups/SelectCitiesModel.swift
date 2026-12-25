//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation
import Observation

/// The cities of the platform, the user's own ones («Мои города») and the city the lists are filtered by
/// (Figma «Выбор города», «Чаты: мои города, редактирование»).
@Observable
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
    /// All the cities by first letter.
    private var sections: [Section]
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
    /// The last list the server confirmed: a refused change goes back to it.
    @ObservationIgnored private var savedMyCityIDs: [String]
    /// The list to send once the request in flight is answered.
    @ObservationIgnored private var pendingMyCityIDs: [String]?
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    @ObservationIgnored private var saveCount = 0
    
    /// `cities` and `myCityIDs` are what shows before `load()`, for previews.
    init(apiClient: SelectAPIClientProtocol,
         userID: String,
         persistsSelection: Bool = true,
         userDefaults: UserDefaults = UserDefaults(suiteName: SelectCitiesModel.suiteName) ?? .standard,
         cities: [SelectCity] = [],
         myCityIDs: [String] = []) {
        self.apiClient = apiClient
        self.cities = cities
        sections = Self.sections(of: cities)
        hasLoaded = !cities.isEmpty
        self.myCityIDs = myCityIDs
        savedMyCityIDs = myCityIDs
        self.userDefaults = userDefaults
        selectionKey = persistsSelection ? "selectedCity.\(userID)" : nil
        selectedCityID = selectionKey.flatMap(userDefaults.string)
    }
    
    var selectedCityName: String {
        selectedCityID.flatMap(cityName) ?? SL10n.screenSelectCityAll
    }
    
    /// The chosen city, `nil` for all cities and while its name isn't known: a list never hides anything without saying why.
    var filterCityID: String? {
        selectedCityID.flatMap { cityName($0) == nil ? nil : $0 }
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
    
    func cityName(_ id: String) -> String? {
        cities.first { $0.id == id }?.name
    }
    
    func load() async {
        // «Чаты» and «Группы» share the chosen city, each with its own model.
        if let selectionKey {
            selectedCityID = userDefaults.string(forKey: selectionKey)
        }
        let previousSaveCount = saveCount
        async let cities = apiClient.cities()
        async let myCities = apiClient.myCities()
        switch await (cities, myCities) {
        case let (.success(cities), .success(myCityIDs)):
            self.cities = cities
            sections = Self.sections(of: cities)
            hasFailed = false
            // A list saved meanwhile is newer than this answer.
            if saveCount == previousSaveCount {
                savedMyCityIDs = myCityIDs
                if saveTask == nil {
                    self.myCityIDs = myCityIDs
                }
            }
        case let (.failure(error), _), let (_, .failure(error)):
            // A request cancelled with its screen didn't fail.
            guard !Task.isCancelled else { return }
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
        guard !query.isEmpty else { return sections }
        return sections.compactMap { section in
            let cities = section.cities.filter { $0.name.localizedStandardContains(query) }
            return cities.isEmpty ? nil : Section(letter: section.letter, cities: cities)
        }
    }
    
    func isMine(_ cityID: String) -> Bool {
        myCityIDs.contains(cityID)
    }
    
    @discardableResult
    func toggleMine(_ cityID: String) -> Task<Void, Never> {
        var cityIDs = myCityIDs
        if let index = cityIDs.firstIndex(of: cityID) {
            cityIDs.remove(at: index)
        } else {
            cityIDs.append(cityID)
        }
        return saveMyCities(cityIDs)
    }
    
    @discardableResult
    func moveMyCities(from source: IndexSet, to destination: Int) -> Task<Void, Never> {
        var cityIDs = myCityIDs
        cityIDs.move(fromOffsets: source, toOffset: destination)
        return saveMyCities(cityIDs)
    }
    
    /// Shows the change at once and saves it. Of the changes made during a request only the last one is sent after it.
    private func saveMyCities(_ cityIDs: [String]) -> Task<Void, Never> {
        myCityIDs = cityIDs
        pendingMyCityIDs = cityIDs
        let task = saveTask ?? Task { await savePendingCities() }
        saveTask = task
        return task
    }
    
    private func savePendingCities() async {
        while let cityIDs = pendingMyCityIDs {
            pendingMyCityIDs = nil
            switch await apiClient.setMyCities(cityIDs) {
            case .success(let saved):
                savedMyCityIDs = saved
                saveCount += 1
            case .failure(let error):
                MXLog.error("Failed saving my cities: \(error)")
            }
            // A newer change stays on the screen, and its own answer decides.
            if pendingMyCityIDs == nil {
                myCityIDs = savedMyCityIDs
            }
        }
        saveTask = nil
    }
    
    private static func sections(of cities: [SelectCity]) -> [Section] {
        let letters = Dictionary(grouping: cities) { String($0.name.prefix(1)).uppercased() }
        return letters
            .map { letter, cities in
                Section(letter: letter, cities: cities.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending })
            }
            // By the rules of the language: by the character codes «Ё» would come before «А».
            .sorted { $0.letter.localizedStandardCompare($1.letter) == .orderedAscending }
    }
}
