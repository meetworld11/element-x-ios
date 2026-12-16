//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// What `seed.py` created on the stand; `test.sh e2e` passes its JSON in `SELECT_E2E_SEED`.
struct SelectStandSeed: Decodable {
    struct User: Decodable {
        let phone: String
        let userID: String
    }
    
    struct Group: Decodable {
        let groupID: String
        let roomID: String
    }
    
    struct Users: Decodable {
        let user: User
        let model: User
        let manager: User
        let admin: User
        let superuser: User
    }
    
    struct Groups: Decodable {
        let open: Group
        let closed: Group
    }
    
    static let openGroupName = "E2E · открытая"
    static let closedGroupName = "E2E · закрытая"
    /// What the Manager's bot writes to the open group for every new device of `users.user`.
    static let managerMessage = "Предложение о встрече (e2e)"
    
    /// The code every sign-in on the stand accepts.
    let code: String
    let users: Users
    let groups: Groups
    
    static func load() throws -> SelectStandSeed {
        guard let json = ProcessInfo.processInfo.environment["SELECT_E2E_SEED"] else {
            throw SelectStandError(description: "SELECT_E2E_SEED is missing: run the tests with Select/Tools/test.sh e2e")
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .custom { path in
            let key = path[path.count - 1].stringValue
            return SeedKey(stringValue: key.hasSuffix("Id") ? key.dropLast(2) + "ID" : key)
        }
        return try decoder.decode(SelectStandSeed.self, from: Data(json.utf8))
    }
    
    private struct SeedKey: CodingKey {
        let stringValue: String
        let intValue: Int? = nil
        
        init(stringValue: String) {
            self.stringValue = stringValue
        }
        
        init?(intValue: Int) {
            nil
        }
    }
}

struct SelectStandError: Error, CustomStringConvertible {
    let description: String
}

/// The stand over HTTPS: what the other people of a scenario do, and what reached the server.
struct SelectStand {
    /// A Matrix session without encryption keys, enough for requests that aren't messages.
    struct Account {
        let userID: String
        let accessToken: String
    }
    
    /// Someone who has just registered and never signed in.
    struct NewUser {
        let userID: String
        let phone: String
        let name: String
        /// Signs in to Matrix once, within a minute.
        let jwt: String
    }
    
    typealias JSON = [String: Any]
    
    private static let api = "https://api.select.test"
    static let homeserver = "https://matrix.select.test"
    
    let seed: SelectStandSeed
    
    // MARK: - Accounts
    
    /// A JWT for a registered number.
    func jwt(phone: String) async throws -> String {
        try await value("jwt", of: verifyCode(phone: phone))
    }
    
    func signIn(_ user: SelectStandSeed.User) async throws -> Account {
        try await signIn(phone: user.phone)
    }
    
    func signIn(phone: String) async throws -> Account {
        let response = try await request("POST", Self.homeserver + "/_matrix/client/v3/login",
                                         body: ["type": "org.matrix.login.jwt", "token": jwt(phone: phone)])
        return try Account(userID: value("user_id", of: response), accessToken: value("access_token", of: response))
    }
    
    /// Ends every session of the account, this one included.
    func signOutEverywhere(_ account: Account) async throws {
        try await request("POST", Self.homeserver + "/_matrix/client/v3/logout/all", as: account, body: [:])
    }
    
    /// Registers a new Model with a random number.
    func register(name: String) async throws -> NewUser {
        let phone = Self.randomPhone()
        let token: String = try await value("registrationToken", of: verifyCode(phone: phone))
        let consents = ["personal_data_processing", "phone_publication"].map { ["type": $0, "version": "2026-12-01"] }
        let response = try await request("POST", Self.api + "/registration/complete",
                                         body: ["registrationToken": token,
                                                "role": "model",
                                                "nick": Self.randomNick(),
                                                "displayName": name,
                                                "cityId": "moscow",
                                                "birthDate": "1990-01-01",
                                                "consents": consents])
        let jwt: String = try value("jwt", of: response)
        return try NewUser(userID: userID(ofJWT: jwt), phone: phone, name: name, jwt: jwt)
    }
    
    /// A Russian number, the country the sign-in screen offers first.
    static func randomPhone() -> String {
        "+79\(Int.random(in: 100_000_000...999_999_999))"
    }
    
    static func randomNick() -> String {
        "e2e_\(UUID().uuidString.prefix(8).lowercased())"
    }
    
    /// The backend puts the local part into `sub`.
    private func userID(ofJWT jwt: String) throws -> String {
        var payload = String(jwt.split(separator: ".").dropFirst().first ?? "")
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        payload += String(repeating: "=", count: (4 - payload.count % 4) % 4)
        let claims = try JSONSerialization.jsonObject(with: Data(base64Encoded: payload) ?? Data()) as? JSON ?? [:]
        return try "@\(value("sub", of: claims) as String):select.test"
    }
    
    private func verifyCode(phone: String) async throws -> JSON {
        // The app may have just asked for a code for this number, or will right after: once a minute is the limit.
        try await resetLimits()
        let challenge = try await request("POST", Self.api + "/auth/otp/request", body: ["phone": phone])
        let result = try await request("POST", Self.api + "/auth/otp/verify",
                                       body: ["requestId": value("requestId", of: challenge) as String, "code": seed.code])
        try await resetLimits()
        return result
    }
    
    /// Clears the limits of sign-in codes.
    func resetLimits() async throws {
        try await request("POST", Self.api + "/test/reset")
    }
    
    // MARK: - Rooms
    
    func membership(of userID: String, in roomID: String, as account: Account) async throws -> String? {
        let response = try await response("GET", roomURL(roomID, "state/m.room.member", userID), as: account)
        return response.json["membership"] as? String
    }
    
    /// Approves a request to join: the app's «Принять» sends the same invite.
    func approve(_ userID: String, in roomID: String, as account: Account) async throws {
        try await request("POST", roomURL(roomID, "invite"), as: account, body: ["user_id": userID])
    }
    
    /// Makes a member of a group its moderator: the app's «Назначить модератором» changes the same level.
    func makeModerator(_ userID: String, in roomID: String, as account: Account) async throws {
        let url = roomURL(roomID, "state/m.room.power_levels") + "/"
        var powerLevels = try await request("GET", url, as: account)
        var users = powerLevels["users"] as? JSON ?? [:]
        guard users[userID] as? Int != 50 else { return }
        users[userID] = 50
        powerLevels["users"] = users
        try await request("PUT", url, as: account, body: powerLevels)
    }
    
    func directRoomIDs(with userID: String, as account: Account) async throws -> [String] {
        let response = try await response("GET", Self.homeserver + "/_matrix/client/v3/user/\(Self.escape(account.userID))/account_data/m.direct",
                                          as: account)
        return response.json[userID] as? [String] ?? []
    }
    
    /// The latest encrypted events of `senderID` that the server shows `account`, newest first.
    func encryptedEventIDs(from senderID: String, in roomID: String, as account: Account) async throws -> [String] {
        let response = try await request("GET", roomURL(roomID, "messages") + "?dir=b&limit=100", as: account)
        let events = response["chunk"] as? [JSON] ?? []
        return events.filter { $0["type"] as? String == "m.room.encrypted" && $0["sender"] as? String == senderID }
            .compactMap { $0["event_id"] as? String }
    }
    
    /// The status and the error code the server answers a deletion with.
    func redact(_ eventID: String, in roomID: String, as account: Account) async throws -> (status: Int, errorCode: String?) {
        let response = try await response("PUT", roomURL(roomID, "redact", eventID, UUID().uuidString), as: account, body: [:])
        return (response.status, response.json["errcode"] as? String)
    }
    
    // MARK: - Complaints
    
    /// The complaint about `userID` with its messages, as the moderators of the platform see it.
    func complaint(about userID: String, as superuser: Account) async throws -> JSON? {
        let list = try await request("GET", Self.api + "/admin/complaints", as: superuser)
        let complaints = list["complaints"] as? [JSON] ?? []
        guard let complaintID = complaints.first(where: { $0["targetUserId"] as? String == userID })?["complaintId"] as? String else { return nil }
        return try await request("GET", Self.api + "/admin/complaints/\(complaintID)", as: superuser)
    }
    
    // MARK: - Requests
    
    private func roomURL(_ roomID: String, _ path: String...) -> String {
        let components = [Self.escape(roomID), path[0]] + path.dropFirst().map(Self.escape)
        return Self.homeserver + "/_matrix/client/v3/rooms/" + components.joined(separator: "/")
    }
    
    private static func escape(_ component: String) -> String {
        component.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? component
    }
    
    private func value<Value>(_ key: String, of json: JSON) throws -> Value {
        guard let value = json[key] as? Value else {
            throw SelectStandError(description: "No \(key) among \(json.keys.sorted())")
        }
        return value
    }
    
    @discardableResult
    private func request(_ method: String, _ url: String, as account: Account? = nil, body: JSON? = nil) async throws -> JSON {
        let response = try await response(method, url, as: account, body: body)
        guard 200..<300 ~= response.status else {
            throw SelectStandError(description: "\(method) \(url) answered \(response.status): \(response.json)")
        }
        return response.json
    }
    
    private func response(_ method: String, _ url: String, as account: Account? = nil, body: JSON? = nil) async throws -> (status: Int, json: JSON) {
        guard let url = URL(string: url) else {
            throw SelectStandError(description: "Invalid URL \(url)")
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        if let body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let account {
            request.setValue("Bearer \(account.accessToken)", forHTTPHeaderField: "Authorization")
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        return (status, (try? JSONSerialization.jsonObject(with: data)) as? JSON ?? [:])
    }
}

/// Repeats `check` until it gives a value: syncs, automatic joins and the backend's mirror take their time.
func eventually<Value>(_ expectation: String,
                       timeout: TimeInterval = 30,
                       isolation: isolated (any Actor)? = #isolation,
                       _ check: () async throws -> Value?) async throws -> Value {
    let deadline = Date.now.addingTimeInterval(timeout)
    while Date.now < deadline {
        if let value = try await check() {
            return value
        }
        try await Task.sleep(for: .milliseconds(500))
    }
    throw SelectStandError(description: "Not in \(Int(timeout)) s: \(expectation)")
}
