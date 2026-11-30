import Foundation

struct PlannerWidgetSnapshot: Codable {
    static let kind = "PlannerToday"
    static let originalGroup = "group.app.planner.personal.ios"

    struct Day: Codable {
        struct Task: Codable, Identifiable {
            let id: String
            let title: String
            let time: String?
        }

        let total: Int
        let tasks: [Task]
    }

    let timezone: String
    let days: [String: Day]

    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timezone) ?? .current
        return calendar
    }

    func day(at date: Date) -> Day? {
        let format = Date.ISO8601FormatStyle(timeZone: calendar.timeZone).year().month().day().dateSeparator(.dash)
        return days[date.formatted(format)]
    }

    static func fileURL(in bundle: Bundle = .main) -> URL? {
        let signedGroups = bundle.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? []
        let plannerGroups = signedGroups.filter {
            $0 == originalGroup || $0.hasPrefix(originalGroup + ".")
        }
        for group in plannerGroups + [originalGroup] {
            if let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) {
                return container.appending(path: "planner-widget.json")
            }
        }
        return nil
    }
}
