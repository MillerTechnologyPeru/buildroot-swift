import Foundation

struct Device: Codable, Equatable {
    var name: String
    var released: Date
    var url: URL
}

@main
struct Main {
    static func main() throws {
        let device = Device(name: "iPhone 5", released: Date(timeIntervalSince1970: 1_348_185_600),
                            url: URL(string: "https://example.com/devices/iphone5?arch=armv7s")!)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(device)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(Device.self, from: data)
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        print(String(decoding: data, as: UTF8.self), decoded == device)
        print(formatter.string(from: decoded.released), calendar.component(.year, from: decoded.released),
              decoded.url.host ?? "", UUID().uuidString.count,
              ProcessInfo.processInfo.operatingSystemVersionString,
              decoded.released.formatted(.iso8601), Locale.current.identifier,
              "naïve café".folding(options: .diacriticInsensitive, locale: nil),
              (1234567.891).formatted(.number.precision(.fractionLength(1))))
        try data.write(to: FileManager.default.temporaryDirectory.appendingPathComponent("device.json"))
    }
}
