import Foundation
import SwiftUI

struct GalleryFilters: Equatable, Sendable {
    enum Sort: String, CaseIterable, Sendable {
        case newestFirst
        case oldestFirst
        case baseCaptionAZ
        case baseCaptionZA

        var title: String {
            switch self {
            case .newestFirst: "Newest first"
            case .oldestFirst: "Oldest first"
            case .baseCaptionAZ: "Caption A-Z"
            case .baseCaptionZA: "Caption Z-A"
            }
        }
    }

    enum CreatedWithin: String, CaseIterable, Sendable {
        case any
        case last24Hours
        case last7Days
        case last30Days
        case last365Days

        var title: String {
            switch self {
            case .any: "Any time"
            case .last24Hours: "Last 24 hours"
            case .last7Days: "Last 7 days"
            case .last30Days: "Last 30 days"
            case .last365Days: "Last 365 days"
            }
        }

        func lowerBoundUnixSeconds(now: Date = Date()) -> Int64? {
            let seconds: TimeInterval? = switch self {
            case .any: nil
            case .last24Hours: 24 * 60 * 60
            case .last7Days: 7 * 24 * 60 * 60
            case .last30Days: 30 * 24 * 60 * 60
            case .last365Days: 365 * 24 * 60 * 60
            }
            guard let seconds else { return nil }
            return Int64(now.addingTimeInterval(-seconds).timeIntervalSince1970)
        }
    }

    enum CategoryMode: String, CaseIterable, Sendable {
        case any
        case categorizedOnly
        case uncategorizedOnly
        case inSelectedAny
        case inSelectedAll

        var title: String {
            switch self {
            case .any: "Any"
            case .categorizedOnly: "Categorized only"
            case .uncategorizedOnly: "Uncategorized only"
            case .inSelectedAny: "In selected (any)"
            case .inSelectedAll: "In selected (all)"
            }
        }
    }

    var sort: Sort = .newestFirst
    var createdWithin: CreatedWithin = .any
    var categoryMode: CategoryMode = .any
    var selectedCategoryIDs: Set<String> = []

    var isActive: Bool {
        sort != .newestFirst ||
        createdWithin != .any ||
        categoryMode != .any ||
        !selectedCategoryIDs.isEmpty
    }

    mutating func reset() {
        self = GalleryFilters()
    }

    func apply(to thumbnails: [NaiVaultThumbnail], now: Date = Date()) -> [NaiVaultThumbnail] {
        let lowerBound = createdWithin.lowerBoundUnixSeconds(now: now)
        let selected = selectedCategoryIDs

        let filtered = thumbnails.filter { thumb in
            if let lowerBound, thumb.createdAt < lowerBound { return false }

            switch categoryMode {
            case .any:
                return true
            case .categorizedOnly:
                return !thumb.categories.isEmpty
            case .uncategorizedOnly:
                return thumb.categories.isEmpty
            case .inSelectedAny:
                guard !selected.isEmpty else { return true }
                return thumb.categories.contains(where: { selected.contains($0.id) })
            case .inSelectedAll:
                guard !selected.isEmpty else { return true }
                let ids = Set(thumb.categories.map(\.id))
                return selected.isSubset(of: ids)
            }
        }

        return filtered.sorted { a, b in
            switch sort {
            case .newestFirst:
                return a.createdAt > b.createdAt
            case .oldestFirst:
                return a.createdAt < b.createdAt
            case .baseCaptionAZ:
                return a.baseCaption.localizedCaseInsensitiveCompare(b.baseCaption) == .orderedAscending
            case .baseCaptionZA:
                return a.baseCaption.localizedCaseInsensitiveCompare(b.baseCaption) == .orderedDescending
            }
        }
    }
}

extension Binding where Value == Set<String> {
    func contains(_ id: String) -> Binding<Bool> {
        Binding<Bool>(
            get: { self.wrappedValue.contains(id) },
            set: { isOn in
                var copy = self.wrappedValue
                if isOn {
                    copy.insert(id)
                } else {
                    copy.remove(id)
                }
                self.wrappedValue = copy
            }
        )
    }
}
