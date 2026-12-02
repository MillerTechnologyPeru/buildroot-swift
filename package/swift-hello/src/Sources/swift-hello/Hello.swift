#if canImport(Foundation)
import Foundation
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#endif
import CxxDemo
import CxxStdlib
#if canImport(System)
import System
#elseif canImport(SystemPackage)
import SystemPackage
#endif
#if canImport(Crypto)
import Crypto
#endif
#if canImport(Collections)
import Collections
#endif
#if canImport(Atomics)
import Atomics
#endif
#if canImport(Numerics)
import Numerics
#endif
#if canImport(HTTPTypes)
import HTTPTypes
#endif

@main
struct Hello {
    static func main() async throws {
        print("Hello, world! 👋")
        // C++ interop
        let sum = demo.add(40, 2)
        precondition(sum == 42)
        print("C++ add(40, 2) = \(sum)")
        let name: std.string = "Swift"
        print(String(demo.greeting(name)))
        // Installed Swift library packages
        #if canImport(System) || canImport(SystemPackage)
        let path = FilePath("/usr/bin/swift-hello")
        print("System FilePath: \(path)")
        #endif
        #if canImport(Crypto)
        let digest = SHA256.hash(data: Data("Swift".utf8))
        print("Crypto SHA256 byte count: \(Array(digest).count)")
        #endif
        #if canImport(Collections)
        var deque: Deque<Int> = [1, 2, 3]
        deque.prepend(0)
        print("Collections Deque: \(Array(deque))")
        #endif
        #if canImport(Atomics)
        let counter = ManagedAtomic<Int>(0)
        counter.wrappingIncrement(by: 41, ordering: .relaxed)
        counter.wrappingIncrement(ordering: .relaxed)
        print("Atomics counter: \(counter.load(ordering: .relaxed))")
        #endif
        #if canImport(Numerics)
        let z = Complex<Double>(3, 4)
        print("Numerics Complex length: \(z.length)")
        #endif
        #if canImport(HTTPTypes)
        let request = HTTPRequest(method: .get, scheme: "https", authority: "swift.org", path: "/")
        print("HTTPTypes request path: \(request.path ?? "nil")")
        #endif
        // Concurrency and typed errors
        let task = Task {
            do { try await errorTest() }
            catch HelloError.cancelled { print("Caught HelloError.cancelled") }
            catch { fatalError("Unexpected error \(error)") }
        }
        await task.value
        for _ in 0 ..< 3 {
            #if canImport(Foundation)
            print(UUID(), Date())
            #endif
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        // Checks
        var checks = Checks()
        checks.checkStandardLibrary()
        #if canImport(Foundation)
        print("Swift Foundation installed")
        checks.checkFoundation()
        #endif
        guard checks.failures == 0 else {
            print("\(checks.failures) check(s) failed")
            exit(1)
        }
        print("All checks passed")
    }
}

enum HelloError: Error {
    case cancelled
}

func errorTest() async throws(HelloError) {
    print("Will throw")
    throw .cancelled
}

/// Checks the parts of the runtime that depend on the target's byte order and
/// calling convention, and that have each been broken on a big-endian target.
struct Checks {

    private(set) var failures = 0

    mutating func check(_ name: String, _ actual: String, _ expected: String) {
        if actual == expected {
            print("PASS \(name): \(actual)")
        } else {
            print("FAIL \(name): \(actual), expected \(expected)")
            failures += 1
        }
    }

    mutating func checkStandardLibrary() {
        // Float digits, which are packed several to a word.
        check("Double description", "\(1.5) \(-2.75) \(1e100)", "1.5 -2.75 1e+100")
    }

    #if canImport(Foundation)
    mutating func checkFoundation() {
        let utc = TimeZone(identifier: "UTC")!
        let epoch = Date(timeIntervalSince1970: 0)
        let enUS = Locale(identifier: "en_US")

        // ICU data: an unreadable package leaves every locale empty, which
        // shows up as empty symbol arrays and unformatted numbers.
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

        // Needs the target's time zone database, which not every image has.
        if let newYork = TimeZone(identifier: "America/New_York") {
            check("New York offset", String(newYork.secondsFromGMT(for: epoch)), "-18000")
        } else {
            print("SKIP New York offset: no time zone database")
        }

        // CoreFoundation's constant strings: with the wrong info word, CF
        // takes them for another type and creating a URL from a path returns
        // NULL.
        check("file URL", URL(fileURLWithPath: "/usr/bin").appendingPathComponent("swift").path, "/usr/bin/swift")

        // va_list: 4- and 8-byte arguments mixed, so an 8-byte one has to be
        // aligned after a 4-byte one.
        check("String(format:)", String(format: "%d|%.2f|%lld|%@|%x", Int32(42), 3.14159, Int64(9_000_000_000), "text", UInt32(255)),
              "42|3.14|9000000000|text|ff")
    }
    #endif
}
