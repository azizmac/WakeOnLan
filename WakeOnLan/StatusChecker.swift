import Foundation
import Network

enum DeviceStatus: Equatable {
    case unknown
    case online
    case offline
    case checking
}

enum StatusChecker {
    /// Checks if a host is reachable by attempting a TCP connection.
    /// Returns .online if the host responds (even with connection refused),
    /// .offline if it times out.
    static func check(host: String) async -> DeviceStatus {
        guard !host.isEmpty else { return .unknown }

        return await withCheckedContinuation { continuation in
            var hasCompleted = false
            let lock = NSLock()
            let startTime = Date()

            func complete(_ status: DeviceStatus) {
                lock.lock()
                defer { lock.unlock() }
                guard !hasCompleted else { return }
                hasCompleted = true
                continuation.resume(returning: status)
            }

            let connection = NWConnection(
                host: .init(host),
                port: 445,
                using: .tcp
            )

            connection.stateUpdateHandler = { state in
                let elapsed = Date().timeIntervalSince(startTime)
                print("[StatusChecker] \(host) state: \(state), elapsed: \(String(format: "%.2f", elapsed))s")
                switch state {
                case .ready:
                    connection.cancel()
                    complete(.online)
                case .failed, .waiting:
                    connection.cancel()
                    // Quick response (RST, refused) = host is reachable
                    // Timeout = host is truly offline
                    complete(elapsed < 2.5 ? .online : .offline)
                case .cancelled:
                    // If cancelled quickly by the system (not our timeout), host responded
                    complete(elapsed < 2.5 ? .online : .offline)
                default:
                    break
                }
            }

            connection.start(queue: .global(qos: .utility))

            DispatchQueue.global().asyncAfter(deadline: .now() + 3.0) {
                connection.cancel()
                complete(.offline)
            }
        }
    }
}
