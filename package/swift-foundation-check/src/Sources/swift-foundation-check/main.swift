// Checks the parts of Foundation that depend on the target's byte order and
// calling convention, and that have each been broken on a big-endian
// target: the ICU data, CoreFoundation's constant strings, va_list and
// float formatting. Prints one line per check; exits 1 if any fails.

import Foundation

var failures = 0

@MainActor
func check(_ name: String, _ actual: @autoclosure () -> String, _ expected: String) {
    let value = actual()
    if value == expected {
        print("PASS \(name): \(value)")
    } else {
        print("FAIL \(name): \(value), expected \(expected)")
        failures += 1
    }
}

let utc = TimeZone(identifier: "UTC")!
let epoch = Date(timeIntervalSince1970: 0)
let enUS = Locale(identifier: "en_US")

// ICU data: an unreadable package leaves every locale empty, which shows
// up as empty symbol arrays and unformatted numbers.
var calendar = Calendar(identifier: .gregorian)
calendar.locale = enUS
calendar.timeZone = utc
check("amSymbol", calendar.amSymbol, "AM")
check("monthSymbols", calendar.monthSymbols.first ?? "none", "January")

let dateFormatter = DateFormatter()
dateFormatter.locale = enUS
dateFormatter.timeZone = utc
dateFormatter.dateFormat = "EEEE, MMMM d, yyyy HH:mm"
check("date", dateFormatter.string(from: epoch), "Thursday, January 1, 1970 00:00")

let numberFormatter = NumberFormatter()
numberFormatter.locale = enUS
numberFormatter.numberStyle = .decimal
check("number", numberFormatter.string(from: 1234567.5) ?? "nil", "1,234,567.5")

check("German name of English", Locale(identifier: "de_DE").localizedString(forLanguageCode: "en") ?? "nil", "Englisch")

let newYork = TimeZone(identifier: "America/New_York")
check("New York offset", String(newYork?.secondsFromGMT(for: epoch) ?? 0), "-18000")

// CoreFoundation's constant strings: with the wrong info word, CF takes
// them for another type and creating a URL from a path returns NULL.
check("file URL", URL(fileURLWithPath: "/usr/bin").appendingPathComponent("swift").path, "/usr/bin/swift")

// va_list: 4- and 8-byte arguments mixed, so an 8-byte one has to be
// aligned after a 4-byte one.
check("String(format:)", String(format: "%d|%.2f|%lld|%@|%x", Int32(42), 3.14159, Int64(9_000_000_000), "text", UInt32(255)),
      "42|3.14|9000000000|text|ff")

// Float digits, which are packed several to a word.
check("Double description", "\(1.5) \(-2.75) \(1e100)", "1.5 -2.75 1e+100")

print(failures == 0 ? "All checks passed" : "\(failures) check(s) failed")
exit(failures == 0 ? 0 : 1)
