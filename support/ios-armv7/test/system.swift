import Darwin
import Dispatch
import CoreFoundation

@main
struct System {
    static func main() {
        let queue = DispatchQueue(label: "work", attributes: .concurrent)
        let group = DispatchGroup()
        var total = 0.0
        let lock = DispatchSemaphore(value: 1)
        for i in 1...4 {
            queue.async(group: group) {
                lock.wait(); total += sqrt(Double(i)); lock.signal()
            }
        }
        group.wait()
        print("pid", getpid(), "total", total, "time", CFAbsoluteTimeGetCurrent())
    }
}
