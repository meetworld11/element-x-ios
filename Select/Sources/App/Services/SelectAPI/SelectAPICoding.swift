//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// JSON coding of the Select backend contract: camelCase keys with `Id` (Swift `ID`) and ISO 8601 dates.
nonisolated enum SelectAPICoding {
    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .custom { codingPath in
            SwiftKey(convertedKey(codingPath[codingPath.count - 1].stringValue, from: "Id", to: "ID"))
        }
        decoder.dateDecodingStrategy = .custom { decoder in
            let string = try decoder.singleValueContainer().decode(String.self)
            guard let date = date(from: string) else {
                throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Invalid date \(string)"))
            }
            return date
        }
        return decoder
    }
    
    static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .custom { codingPath in
            SwiftKey(convertedKey(codingPath[codingPath.count - 1].stringValue, from: "ID", to: "Id"))
        }
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return encoder
    }
    
    /// An RFC 3339 date-time, with or without fractional seconds (the contract examples have none, the backend may).
    static func date(from string: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        if let date = formatter.date(from: string) {
            return date
        }
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: string)
    }
    
    /// Replaces `from` where it ends a word: at the end of the key, before an uppercase letter or a final `s`.
    static func convertedKey(_ key: String, from: String, to: String) -> String {
        var result = ""
        var index = key.startIndex
        while index < key.endIndex {
            if key[index...].hasPrefix(from) {
                let next = key.index(index, offsetBy: from.count)
                let endsWord = next == key.endIndex
                    || key[next].isUppercase
                    || (key[next] == "s" && key.index(after: next) == key.endIndex)
                if endsWord {
                    result += to
                    index = next
                    continue
                }
            }
            result.append(key[index])
            index = key.index(after: index)
        }
        return result
    }
    
    private struct SwiftKey: CodingKey {
        let stringValue: String
        let intValue: Int? = nil
        
        init(_ stringValue: String) {
            self.stringValue = stringValue
        }
        
        init?(stringValue: String) {
            self.stringValue = stringValue
        }
        
        init?(intValue: Int) {
            nil
        }
    }
}

/// A calendar date without time or time zone, `yyyy-MM-dd` on the wire (`format: date`).
nonisolated struct SelectCalendarDate: Codable, Equatable, Comparable, Sendable {
    let year: Int
    let month: Int
    let day: Int
    
    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }
    
    init(from decoder: Decoder) throws {
        let string = try decoder.singleValueContainer().decode(String.self)
        let parts = string.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, string.count == 10 else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Invalid date \(string)"))
        }
        self.init(year: parts[0], month: parts[1], day: parts[2])
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(String(format: "%04d-%02d-%02d", year, month, day))
    }
    
    static func < (lhs: SelectCalendarDate, rhs: SelectCalendarDate) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}

/// Any JSON value, for the free-form objects of the contract (`AuditEntry.details`).
nonisolated enum SelectJSONValue: Codable, Equatable, Sendable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([SelectJSONValue])
    case object([String: SelectJSONValue])
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let bool = try? container.decode(Bool.self) {
            self = .bool(bool)
        } else if let number = try? container.decode(Double.self) {
            self = .number(number)
        } else if let string = try? container.decode(String.self) {
            self = .string(string)
        } else if let array = try? container.decode([SelectJSONValue].self) {
            self = .array(array)
        } else {
            self = try .object(container.decode([String: SelectJSONValue].self))
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let value): try container.encode(value)
        case .number(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        }
    }
}
