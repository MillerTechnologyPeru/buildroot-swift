import Synchronization
import Observation

@Observable final class Model { var count = 0 }

@main
struct Main {
    static func main() {
        let counter = Mutex(0)
        counter.withLock { $0 += 1 }
        let model = Model(); model.count += 1
        if let match = "armv7-apple-ios10.0".firstMatch(of: #/ios(\d+)\.(\d+)/#) {
            print("iOS", match.1, match.2, counter.withLock { $0 }, model.count)
        }
    }
}
