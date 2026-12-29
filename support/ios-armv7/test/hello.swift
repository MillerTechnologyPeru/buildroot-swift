struct Point: CustomStringConvertible {
    var x: Int, y: Int
    var description: String { "(\(x), \(y))" }
}

func sum(_ values: [Int]) async -> Int { values.reduce(0, +) }

@main
struct Hello {
    static func main() async {
        let points = (1...3).map { Point(x: $0, y: $0 * $0) }
        print("Hello from armv7 iOS:", points)
        print("pointer width:", MemoryLayout<Int>.size * 8)
        print("sum:", await sum(points.map(\.y)))
    }
}
