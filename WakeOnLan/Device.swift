import Foundation

struct Device: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var macAddress: String
    var ipAddress: String
    var port: UInt16 = 9
    var broadcastAddress: String = "255.255.255.255"

    var formattedMAC: String {
        let cleaned = macAddress
            .replacingOccurrences(of: ":", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")
            .uppercased()
        guard cleaned.count == 12 else { return macAddress.uppercased() }
        return stride(from: 0, to: 12, by: 2).map { offset in
            let start = cleaned.index(cleaned.startIndex, offsetBy: offset)
            let end = cleaned.index(start, offsetBy: 2)
            return String(cleaned[start..<end])
        }.joined(separator: ":")
    }
}
