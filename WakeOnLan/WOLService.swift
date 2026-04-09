import Foundation

enum WOLError: LocalizedError {
    case invalidMACAddress
    case socketFailed
    case broadcastFailed
    case sendFailed

    var errorDescription: String? {
        switch self {
        case .invalidMACAddress: "Invalid MAC address. Use format: AA:BB:CC:DD:EE:FF"
        case .socketFailed: "Could not create network socket"
        case .broadcastFailed: "Could not enable broadcast mode"
        case .sendFailed: "Failed to send Wake-on-LAN packet"
        }
    }
}

enum WOLService {
    static func send(to device: Device) throws {
        let macBytes = try parseMACAddress(device.macAddress)
        let packet = magicPacket(mac: macBytes)
        try broadcast(packet, to: device.broadcastAddress, port: device.port)
    }

    private static func parseMACAddress(_ address: String) throws -> [UInt8] {
        let hex = address
            .replacingOccurrences(of: ":", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")

        guard hex.count == 12 else { throw WOLError.invalidMACAddress }

        var bytes: [UInt8] = []
        var i = hex.startIndex
        for _ in 0..<6 {
            let next = hex.index(i, offsetBy: 2)
            guard let byte = UInt8(hex[i..<next], radix: 16) else {
                throw WOLError.invalidMACAddress
            }
            bytes.append(byte)
            i = next
        }
        return bytes
    }

    private static func magicPacket(mac: [UInt8]) -> Data {
        var data = Data(repeating: 0xFF, count: 6)
        for _ in 0..<16 {
            data.append(contentsOf: mac)
        }
        return data
    }

    private static func broadcast(_ data: Data, to address: String, port: UInt16) throws {
        let fd = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
        guard fd >= 0 else { throw WOLError.socketFailed }
        defer { close(fd) }

        var yes: Int32 = 1
        guard setsockopt(fd, SOL_SOCKET, SO_BROADCAST, &yes, socklen_t(MemoryLayout<Int32>.size)) == 0 else {
            throw WOLError.broadcastFailed
        }

        var addr = sockaddr_in()
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = port.bigEndian
        addr.sin_addr.s_addr = inet_addr(address)

        let sent = data.withUnsafeBytes { buf in
            withUnsafePointer(to: &addr) { ptr in
                ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sa in
                    sendto(fd, buf.baseAddress, buf.count, 0, sa, socklen_t(MemoryLayout<sockaddr_in>.size))
                }
            }
        }

        guard sent == data.count else { throw WOLError.sendFailed }
    }
}
