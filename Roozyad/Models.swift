import Foundation

struct Person: Codable, Identifiable, Equatable {
    var id: Int64
    var name: String
    var jYear: Int
    var jMonth: Int
    var jDay: Int
    var note: String?
    var category: String
    var occasion: String

    enum CodingKeys: String, CodingKey { case id, name, jYear, jMonth, jDay, note, category, occasion }
    init(id: Int64 = 0, name: String, jYear: Int, jMonth: Int, jDay: Int, note: String? = nil, category: String = "سایر", occasion: String = "تولد") {
        self.id = id; self.name = name; self.jYear = jYear; self.jMonth = jMonth; self.jDay = jDay; self.note = note; self.category = category; self.occasion = occasion
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(Int64.self, forKey: .id) ?? 0
        name = try c.decode(String.self, forKey: .name)
        jYear = try c.decode(Int.self, forKey: .jYear)
        jMonth = try c.decode(Int.self, forKey: .jMonth)
        jDay = try c.decode(Int.self, forKey: .jDay)
        note = try c.decodeIfPresent(String.self, forKey: .note)
        category = try c.decodeIfPresent(String.self, forKey: .category) ?? "سایر"
        occasion = try c.decodeIfPresent(String.self, forKey: .occasion) ?? "تولد"
    }
}
let categories = ["خانواده", "بستگان", "همکاران", "دوستان", "سایر"]
let defaultOccasions = ["تولد", "سالگرد ازدواج", "سالگرد نامزدی", "سالگرد عقد", "سالگرد درگذشت"]
let months = ["فروردین", "اردیبهشت", "خرداد", "تیر", "مرداد", "شهریور", "مهر", "آبان", "آذر", "دی", "بهمن", "اسفند"]
func fa(_ n: Int) -> String { String(n).map { c in c.wholeNumberValue.map { Array("۰۱۲۳۴۵۶۷۸۹")[$0] } ?? c }.reduce(into: "") { $0.append($1) } }
func normalized(_ s: String) -> String { s.replacingOccurrences(of: "ي", with: "ی").replacingOccurrences(of: "ك", with: "ک").replacingOccurrences(of: "\u{200c}", with: "").trimmingCharacters(in: .whitespacesAndNewlines) }
struct Jalali {
    static var calendar: Calendar { var c = Calendar(identifier: .persian); c.timeZone = .current; return c }
    static var year: Int { calendar.component(.year, from: Date()) }
    static func length(_ year: Int, _ month: Int) -> Int {
        guard (1...12).contains(month), let start = calendar.date(from: DateComponents(year: year, month: month, day: 1)) else { return 0 }
        return calendar.range(of: .day, in: .month, for: start)?.count ?? 0
    }
    static func date(_ year: Int, _ month: Int, _ day: Int) -> Date? {
        guard day >= 1, day <= length(year, month) else { return nil }
        return calendar.date(from: DateComponents(year: year, month: month, day: day))
    }
    static func valid(_ p: Person) -> Bool {
        !normalized(p.name).isEmpty && !normalized(p.occasion).isEmpty && !normalized(p.category).isEmpty && (year-120...year).contains(p.jYear) && (1...12).contains(p.jMonth) && p.jDay >= 1 && p.jDay <= length(p.jYear,p.jMonth)
    }
    static func display(_ p: Person) -> String { "\(fa(p.jDay)) \(months[min(11,max(0,p.jMonth-1))]) \(fa(p.jYear))" }
    static func next(_ p: Person, from now: Date = Date()) -> Date {
        let today = calendar.startOfDay(for: now), y = calendar.component(.year, from: today)
        func event(_ year: Int) -> Date { date(year,p.jMonth,min(p.jDay,max(1,length(year,p.jMonth)))) ?? today }
        let first = event(y); return first >= today ? first : event(y+1)
    }
    static func days(_ p: Person, from now: Date = Date()) -> Int { calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: next(p,from: now)).day ?? 0 }
}
struct Filters {
    var query = ""
    var category: String? = nil
    var occasion: String? = nil
    var anniversaries = false
    func matches(_ p: Person) -> Bool {
        (normalized(query).isEmpty || normalized(p.name).localizedCaseInsensitiveContains(normalized(query))) &&
        (category == nil || p.category == category) && (anniversaries ? normalized(p.occasion).contains("سالگرد") : (occasion == nil || p.occasion == occasion))
    }
}
enum BackupError: LocalizedError { case invalid, duplicate, locked; var errorDescription: String? { switch self { case .invalid: return "فایل یا اطلاعات معتبر نیست."; case .duplicate: return "شناسه تکراری در فایل محلی."; case .locked: return "فایل محلی خوانده نشد؛ برای جلوگیری از حذف داده‌ها ذخیره غیرفعال است." } } }
struct Backup {
    static func decode(_ data: Data) throws -> [Person] { let rows = try JSONDecoder().decode([Person].self, from: data); guard rows.allSatisfy(Jalali.valid) else { throw BackupError.invalid }; return rows }
    static func encode(_ rows: [Person]) throws -> Data { let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted,.sortedKeys]; return try encoder.encode(rows) }
    static func merging(_ incoming: [Person], into old: [Person]) -> [Person] {
        var result = old
        var used = Set(old.map(\.id)); var next: Int64 = 1
        for var person in incoming {
            if result.contains(where: { $0.name == person.name && $0.jYear == person.jYear && $0.jMonth == person.jMonth && $0.jDay == person.jDay && $0.occasion == person.occasion && $0.category == person.category && $0.note == person.note }) { continue }
            while used.contains(next) { next += 1 }
            person.id = next; used.insert(next); result.append(person)
        }
        return result
    }
}
struct ReminderSettings: Codable, Equatable { var enabled = true; var sameDay = true; var advance = 1; var hour = 9; var minute = 0 }
func messages(_ p: Person) -> [(String,String)] {
    let rows: [(String,String)]
    switch p.occasion {
    case "تولد": rows = [("صمیمی و گرم","🎂 {name} عزیز، تولدت مبارک! امیدوارم سالی پر از شادی، سلامتی و موفقیت پیش رو داشته باشی. 🌹"),("شاد و دوستانه","🎉 تولدت مبارک {name} جان! همیشه شاد و سلامت باشی و همه‌ی آرزوهات برآورده بشه."),("احساسی","🌸 {name} عزیزم، زادروزت پرمهر و پر از لحظه‌های خوب! سال جدید زندگیت پر از خوشی باشه."),("کوتاه","🎈 تولدت مبارک! ممنونم که هستی {name} عزیز."),("رسمی","🎁 سالروز تولدت مبارک {name} گرامی. آرزوی سلامتی و آرامش برای شما."),("خودمانی","💐 {name} جان، تولدت مبارک! 🎂")]
    case "سالگرد درگذشت": rows = [("گرامیداشت","در سالگرد درگذشت {name}، یادش را گرامی می‌داریم."),("یاد و خاطره","یاد و خاطرهٔ {name} همیشه با ماست.")]
    case "سالگرد ازدواج", "سالگرد نامزدی", "سالگرد عقد": rows = [("صمیمی","{name} عزیز، \(p.occasion) مبارک!"),("رسمی","\(p.occasion) را به {name} گرامی تبریک می‌گویم.")]
    default: rows = [("کوتاه","به یاد \(p.occasion) · {name}"),("صمیمی","{name} عزیز، امروز به مناسبت \(p.occasion) به یادت هستم.")]
    }
    return rows.map { ($0.0,$0.1.replacingOccurrences(of: "{name}", with: p.name)) }
}
