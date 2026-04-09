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
                switch state {
                case .ready:
                    connection.cancel()
                    complete(.online)
                case .failed(let error):
                    connection.cancel()
                    if case .posix(let code) = error, code == .ECONNREFUSED {
                        complete(.online)
                    } else {
                        complete(.offline)
                    }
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
