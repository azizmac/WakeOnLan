import SwiftUI

@Observable
@MainActor
final class DeviceStore {
    var devices: [Device] = []
    var statuses: [UUID: DeviceStatus] = [:]
    var wakeResults: [UUID: WakeResult] = [:]

    enum WakeResult: Equatable {
        case sending
        case sent
        case failed(String)
    }

    private let saveKey = "WOL_SavedDevices"
    private var monitorTask: Task<Void, Never>?

    init() {
        load()
        startMonitoring()
    }

    func addDevice(_ device: Device) {
        devices.append(device)
        save()
        checkStatus(for: device)
    }

    func removeDevices(at offsets: IndexSet) {
        let ids = offsets.map { devices[$0].id }
        devices.remove(atOffsets: offsets)
        for id in ids {
            statuses.removeValue(forKey: id)
            wakeResults.removeValue(forKey: id)
        }
        save()
    }

    func removeDevice(_ device: Device) {
        if let index = devices.firstIndex(where: { $0.id == device.id }) {
            devices.remove(at: index)
            statuses.removeValue(forKey: device.id)
            wakeResults.removeValue(forKey: device.id)
            save()
        }
    }

    func updateDevice(_ device: Device) {
        if let index = devices.firstIndex(where: { $0.id == device.id }) {
            devices[index] = device
            save()
        }
    }

    func wake(_ device: Device) {
        wakeResults[device.id] = .sending

        Task {
            do {
                try WOLService.send(to: device)
                wakeResults[device.id] = .sent
                try? await Task.sleep(for: .seconds(5))
                checkStatus(for: device)
                try? await Task.sleep(for: .seconds(3))
                wakeResults.removeValue(forKey: device.id)
            } catch {
                wakeResults[device.id] = .failed(error.localizedDescription)
                try? await Task.sleep(for: .seconds(5))
                wakeResults.removeValue(forKey: device.id)
            }
        }
    }

    func checkStatus(for device: Device) {
        statuses[device.id] = .checking
        Task {
            let status = await StatusChecker.check(host: device.ipAddress)
            statuses[device.id] = status
        }
    }

    func refreshAllStatuses() {
        for device in devices {
            checkStatus(for: device)
        }
    }

    func status(for device: Device) -> DeviceStatus {
        statuses[device.id] ?? .unknown
    }

    func wakeResult(for device: Device) -> WakeResult? {
        wakeResults[device.id]
    }

    // MARK: - Persistence

    private func save() {
        if let data = try? JSONEncoder().encode(devices) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let decoded = try? JSONDecoder().decode([Device].self, from: data) {
            devices = decoded
        }
    }

    // MARK: - Monitoring

    private func startMonitoring() {
        monitorTask?.cancel()
        monitorTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                self.refreshAllStatuses()
                try? await Task.sleep(for: .seconds(30))
            }
        }
    }
}
