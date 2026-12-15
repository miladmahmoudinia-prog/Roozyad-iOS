import Foundation
import SwiftUI
import UserNotifications

@MainActor final class Store: ObservableObject {
    @Published private(set) var people: [Person] = []
    @Published private(set) var settings = ReminderSettings()
    @Published var error: String?
    @Published private(set) var locked = false
    private let file: URL
    private var notificationTask: Task<Void,Never>?
    init() {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Roozyad", isDirectory: true)
        file = folder.appendingPathComponent("people.json")
        #if DEBUG
        if ScreenshotMode.enabled {
            let cal = Jalali.calendar
            let now = Date()
            let samples: [(String,String,String,Int,Int)] = [
                ("سارا احمدی","دوستان","تولد",2,28),
                ("مریم و علی","خانواده","سالگرد ازدواج",7,8),
                ("آراد رضایی","خانواده","تولد",12,12),
                ("نگار محمدی","همکاران","روز آشنایی",19,5),
                ("نیلوفر و امیر","بستگان","سالگرد نامزدی",25,3)
            ]
            people = samples.enumerated().map { index, sample in
                let event = cal.date(byAdding: .day, value: sample.3, to: now) ?? now
                let parts = cal.dateComponents([.year,.month,.day],from:event)
                let y = (parts.year ?? Jalali.year) - sample.4
                let m = parts.month ?? 1
                return Person(id: Int64(index+1),name:sample.0,jYear:y,jMonth:m,jDay:min(parts.day ?? 1,Jalali.length(y,m)),category:sample.1,occasion:sample.2)
            }
            return
        }
        #endif
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: file.path) {
                let rows = try Backup.decode(Data(contentsOf: file))
                guard Set(rows.map(\.id)).count == rows.count else { throw BackupError.duplicate }
                people = rows
            }
        } catch { locked = true; self.error = error.localizedDescription }
        if let data = UserDefaults.standard.data(forKey: "reminders"), let saved = try? JSONDecoder().decode(ReminderSettings.self, from: data) { settings = saved }
    }
    @discardableResult func commit(_ rows: [Person]) -> Bool {
        if ScreenshotMode.enabled { people = rows; return true }
        do {
            guard !locked else { throw BackupError.locked }
            guard rows.allSatisfy(Jalali.valid), Set(rows.map(\.id)).count == rows.count else { throw BackupError.invalid }
            try Backup.encode(rows).write(to: file, options: [.atomic,.completeFileProtectionUntilFirstUserAuthentication])
            people = rows; schedule(); return true
        } catch { self.error = error.localizedDescription; return false }
    }
    func save(_ person: Person) -> Bool {
        var p = person; var rows = people
        if p.id == 0 { var id: Int64 = 1; let ids = Set(rows.map(\.id)); while ids.contains(id) { id += 1 }; p.id = id; rows.append(p) }
        else if let i = rows.firstIndex(where: { $0.id == p.id }) { rows[i] = p }
        else { error = "مناسبت موردنظر دیگر وجود ندارد."; return false }
        return commit(rows)
    }
    func delete(_ p: Person) { commit(people.filter { $0.id != p.id }) }
    func restore(_ rows: [Person], replace: Bool) { commit(Backup.merging(rows, into: replace ? [] : people)) }
    func saveSettings(_ value: ReminderSettings) {
        settings = value
        if ScreenshotMode.enabled { return }
        if let data = try? JSONEncoder().encode(value) { UserDefaults.standard.set(data, forKey: "reminders") }
        schedule(requestPermission: value.enabled)
    }
    func schedule(requestPermission: Bool = false) {
        if ScreenshotMode.enabled { return }
        notificationTask?.cancel()
        let rows = people, config = settings
        notificationTask = Task {
            let center = UNUserNotificationCenter.current()
            if requestPermission { do { _ = try await center.requestAuthorization(options: [.alert,.sound,.badge]) } catch { self.error = error.localizedDescription } }
            guard !Task.isCancelled else { return }
            let pending = await center.pendingNotificationRequests()
            guard !Task.isCancelled else { return }
            center.removePendingNotificationRequests(withIdentifiers: pending.filter { $0.identifier.hasPrefix("roozyad-") }.map(\.identifier))
            guard config.enabled, !locked else { return }
            let authorization = await center.notificationSettings()
            guard authorization.authorizationStatus == .authorized || authorization.authorizationStatus == .provisional else { return }
            let now = Date(), cal = Jalali.calendar, year = Jalali.year
            var dates: [(Date,Person,Int)] = []
            for person in rows {
                for y in year...(year+2) {
                    guard let event = Jalali.date(y,person.jMonth,min(person.jDay,Jalali.length(y,person.jMonth))) else { continue }
                    for days in (config.sameDay ? [0,max(1,min(30,config.advance))] : [max(1,min(30,config.advance))]) {
                        guard let day = cal.date(byAdding: .day,value: -days,to: event), let fire = cal.date(bySettingHour: config.hour,minute: config.minute,second: 0,of: day), fire > now else { continue }
                        dates.append((fire,person,days))
                    }
                }
            }
            // iOS pending notifications are limited; keep the earliest events and refresh on launch/edits.
            for (fire,p,days) in dates.sorted(by: { $0.0 < $1.0 }).prefix(60) {
                guard !Task.isCancelled else { return }
                let content = UNMutableNotificationContent(); content.title = "روزیاد"; content.sound = .default
                content.body = days == 0 ? "امروز \(p.occasion) \(p.name) است" : "\(fa(days)) روز دیگر \(p.occasion) \(p.name) است"
                let components = Calendar.current.dateComponents([.year,.month,.day,.hour,.minute], from: fire)
                let trigger = UNCalendarNotificationTrigger(dateMatching: components,repeats: false)
                let request = UNNotificationRequest(identifier: "roozyad-\(p.id)-\(Int(fire.timeIntervalSince1970))", content: content, trigger: trigger)
                do { try await center.add(request) } catch { self.error = "تنظیم یادآوری ناموفق بود."; return }
            }
        }
    }
}
