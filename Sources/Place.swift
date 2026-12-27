// A folder that Stow tidies, and when it sorts new files there by itself.

import Foundation

enum AutoSort: String, Codable, CaseIterable, Sendable {
    case off            // Stow suggests a folder in the menu bar and waits
    case onArrival
    case scheduled
}

struct Schedule: Codable, Equatable, Sendable {
    var weekday: Int?       // 1 is Sunday, as in Calendar. nil means every day
    var hour = 18
    var minute = 0

    // The newest planned time before `now`.
    func last(before now: Date, calendar: Calendar = .current) -> Date? {
        calendar.nextDate(after: now, matching: DateComponents(hour: hour, minute: minute, weekday: weekday),
                          matchingPolicy: .nextTime, direction: .backward)
    }

    // "daily at 18:00" or "every Friday at 18:00"
    func title(calendar: Calendar = .current) -> String {
        let time = calendar.date(from: DateComponents(year: 2001, month: 1, day: 1, hour: hour, minute: minute)) ?? .distantPast
        let day = weekday.map { "every \(calendar.standaloneWeekdaySymbols[$0 - 1])" } ?? "daily"
        return "\(day) at \(time.formatted(date: .omitted, time: .shortened))"
    }
}

struct Place: Codable, Equatable, Identifiable, Sendable {
    static let desktopID = "desktop"

    let id: String
    var path: String
    private(set) var autoSort = AutoSort.off
    private(set) var schedule = Schedule()
    private(set) var includesOlder = false      // for a schedule only
    private(set) var since: Date?               // auto-sort leaves files from before this alone
    private(set) var lastRun: Date?
    // The folders in this place that you let Stow use. Optional, so older settings
    // still load.
    private var chosen: [Folder]?
    var yours: [Folder] {
        get { chosen ?? [] }
        set { chosen = newValue.isEmpty ? nil : newValue.map { var folder = $0; folder.isYours = true; return folder } }
    }

    // The new folders from the slider that you sorted files into. They belong to this
    // place only, and count while they are on the disk.
    private var addedFolders: [Folder]?
    var added: [Folder] {
        get { addedFolders ?? [] }
        set { addedFolders = newValue.isEmpty ? nil : newValue }
    }

    // The folders that Stow made here, by their number on the disk. A name would not
    // do: you can take one away and make your own with the same name.
    private var madeFolders: Set<UInt64>?
    var made: Set<UInt64> {
        get { madeFolders ?? [] }
        set { madeFolders = newValue.isEmpty ? nil : newValue }
    }

    init(id: String, path: String) {
        self.id = id
        self.path = path
    }

    var url: URL { URL(fileURLWithPath: path, isDirectory: true) }

    mutating func set(_ new: AutoSort, now: Date = Date()) {
        guard new != autoSort else { return }
        if autoSort == .off { since = now }
        autoSort = new
        lastRun = now        // a time that has passed today must not count as missed
    }

    mutating func set(_ new: Schedule, now: Date = Date()) {
        guard new != schedule else { return }
        schedule = new
        lastRun = now
    }

    // The clock can have been ahead when Stow wrote these down. With a time in the
    // future, auto-sort would wait for it.
    mutating func correct(now: Date) {
        if let since, since > now { self.since = now }
        if let lastRun, lastRun > now { self.lastRun = now }
    }

    mutating func set(includesOlder: Bool) { self.includesOlder = includesOlder }
    mutating func ran(at date: Date) { lastRun = date }

    // True when a planned time has passed since the last run. After sleep or a
    // restart this is still true, so a missed run happens once.
    func isDue(now: Date, calendar: Calendar = .current) -> Bool {
        guard autoSort == .scheduled, let planned = schedule.last(before: now, calendar: calendar) else { return false }
        return planned > lastRun ?? .distantFuture
    }

    // Whether Stow may move this file without asking.
    func mayMove(_ file: LooseFile) -> Bool {
        switch autoSort {
        case .off: false
        case .onArrival: file.added >= since ?? .distantFuture
        case .scheduled: includesOlder || file.added >= since ?? .distantFuture
        }
    }

    // MARK: Words

    var isDesktop: Bool { id == Self.desktopID }
    var name: String { isDesktop ? "Desktop" : url.lastPathComponent }
    var called: String { isDesktop ? "your Desktop" : name }             // "Stow can't read your Desktop"
    var here: String { isDesktop ? "on your Desktop" : "in \(name)" }     // "25 files on your Desktop"
    var leave: String { isDesktop ? "Leave on Desktop" : "Leave in \(name)" }
}
