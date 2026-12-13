//
//  TextTypes.swift
//  SwiftLI
//
//  Created by Keisuke Chinone on 2026/11/08.
//

import Foundation

/// How the lines of a multi-line ``Text`` align within the text's width,
/// mirroring SwiftUI's `TextAlignment`.
///
/// Opaque, like every SwiftLI value type: compare with `==`, never switch.
public struct TextAlignment: Equatable, Hashable, Sendable {
    private enum Kind: Hashable, Sendable { case leading, center, trailing }
    private let kind: Kind

    /// Lines start at the leading edge (the default).
    public static let leading = TextAlignment(kind: .leading)
    /// Lines are centred within the widest line.
    public static let center = TextAlignment(kind: .center)
    /// Lines end at the trailing edge.
    public static let trailing = TextAlignment(kind: .trailing)
}

public extension Text {
    /// Where a line-limited text drops characters, mirroring SwiftUI's
    /// `Text.TruncationMode`.
    struct TruncationMode: Equatable, Hashable, Sendable {
        private enum Kind: Hashable, Sendable { case head, tail, middle }
        private let kind: Kind

        /// Drop the start: `…end of the text`.
        public static let head = TruncationMode(kind: .head)
        /// Drop the end: `start of the text…` (the default).
        public static let tail = TruncationMode(kind: .tail)
        /// Drop the centre: `start…end`.
        public static let middle = TruncationMode(kind: .middle)
    }

    /// How a date is rendered by ``Text/init(_:style:)``, mirroring SwiftUI's
    /// `Text.DateStyle`.
    struct DateStyle: Equatable, Sendable {
        enum Kind: Equatable, Sendable { case time, date, relative, offset, timer }
        let kind: Kind

        /// The time only (`9:41 AM`).
        public static let time = DateStyle(kind: .time)
        /// The date only (`Jun 3, 2026`).
        public static let date = DateStyle(kind: .date)
        /// The interval to now in words (`3 hours ago`, `in 2 days`).
        public static let relative = DateStyle(kind: .relative)
        /// The signed interval to now (`+3 hours`, `-2 minutes`).
        public static let offset = DateStyle(kind: .offset)
        /// A running clock of the interval to now (`1:02:45`).
        public static let timer = DateStyle(kind: .timer)

        /// The largest whole unit of `seconds` spelled out (`3 hours`).
        private static func describe(_ seconds: TimeInterval) -> String {
            let units: [(String, Double)] = [("day", 86400), ("hour", 3600), ("minute", 60), ("second", 1)]
            for (name, size) in units where seconds >= size {
                let count = Int(seconds / size)
                return "\(count) \(name)\(count == 1 ? "" : "s")"
            }
            return "0 seconds"
        }

        /// The text for `date` right now.
        func format(_ date: Date) -> String {
            switch kind {
            case .time:
                return date.formatted(date: .omitted, time: .shortened)
            case .date:
                return date.formatted(date: .abbreviated, time: .omitted)
            case .relative:
                #if canImport(Darwin)
                let formatter = RelativeDateTimeFormatter()
                formatter.unitsStyle = .full
                return formatter.localizedString(for: date, relativeTo: Date())
                #else
                let interval = date.timeIntervalSinceNow
                let magnitude = Self.describe(abs(interval))
                return interval < 0 ? "\(magnitude) ago" : "in \(magnitude)"
                #endif
            case .offset:
                let interval = date.timeIntervalSinceNow
                let magnitude = Self.describe(abs(interval))
                return (interval < 0 ? "-" : "+") + magnitude
            case .timer:
                let total = Int(abs(date.timeIntervalSinceNow))
                let hours = total / 3600, minutes = total % 3600 / 60, seconds = total % 60
                let ss = seconds < 10 ? "0\(seconds)" : "\(seconds)"
                if hours > 0 {
                    return "\(hours):\(minutes < 10 ? "0" : "")\(minutes):\(ss)"
                }
                return "\(minutes):\(ss)"
            }
        }

        /// How often a live session should redraw the text so it stays
        /// current, or `nil` for a style that never changes.
        var refreshInterval: TimeInterval? {
            switch kind {
            case .time, .date: return nil
            case .relative, .offset: return 60
            case .timer: return 1
            }
        }
    }
}
