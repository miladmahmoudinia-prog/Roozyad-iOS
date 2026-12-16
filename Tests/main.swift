import Foundation
let year = Jalali.year
let p = Person(id: 5, name: "سارا", jYear: year - 20, jMonth: 1, jDay: 1, category: "دوستان", occasion: "سالگرد آشنایی")
precondition(Jalali.valid(p))
precondition(Jalali.length(year, 1) == 31)
precondition(Jalali.date(year, 13, 1) == nil)
let nowruz = Jalali.date(year,1,1)!
precondition(Jalali.days(p,from: nowruz) == 0)
precondition(Filters(category: "دوستان",anniversaries: true).matches(p))
precondition(!Filters(category: "خانواده",anniversaries: true).matches(p))
precondition(Filters(occasion: "سالگرد آشنایی").matches(p))
let bytes = try Backup.encode([p]); let restored = try Backup.decode(bytes)
precondition(restored == [p])
let legacy = Data("[{\"name\":\"علی\",\"jYear\":\(year-10),\"jMonth\":2,\"jDay\":2}]".utf8)
let older = try Backup.decode(legacy)
precondition(older[0].occasion == "تولد" && older[0].category == "سایر")
let combined = Backup.merging(restored + older, into: [p])
precondition(combined.count == 2 && Set(combined.map(\.id)).count == 2)
precondition(messages(p).allSatisfy { !$0.1.contains("{name}") })
precondition(fa(123) == "۱۲۳")
print("Date, filtering, backup, import and message tests passed")

// Store version checks: numeric comparison, not string ordering.
precondition(PublishedVersion(version:"1.10.0").isNewer(than:"1.9.9") == true)
precondition(PublishedVersion(version:"1.0.0").isNewer(than:"1.0") == false)
precondition(PublishedVersion(version:"1.0.0").isNewer(than:"1.0.1") == false)
precondition(PublishedVersion(version:"invalid").isNewer(than:"1.0.0") == nil)
precondition(PublishedVersion(version:"1..2").isNewer(than:"1.0.0") == nil)
