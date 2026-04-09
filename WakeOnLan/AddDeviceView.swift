import SwiftUI

struct AddDeviceView: View {
    @Environment(DeviceStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var editingDevice: Device?

    @State private var name = ""
    @State private var macAddress = ""
    @State private var ipAddress = ""
    @State private var broadcastAddress = "255.255.255.255"
    @State private var port = "9"

    private var isEditing: Bool { editingDevice != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Device Information") {
                    TextField("Name", text: $name, prompt: Text("e.g. Gaming PC"))
                    TextField("MAC Address", text: $macAddress, prompt: Text("AA:BB:CC:DD:EE:FF"))
                        .monospaced()
                    TextField("IP Address", text: $ipAddress, prompt: Text("192.168.1.100"))
                        .monospaced()
                }

                Section("Advanced") {
                    TextField("Broadcast Address", text: $broadcastAddress)
                        .monospaced()
                    TextField("Port", text: $port)
                        .monospaced()
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "Edit Device" : "New Device")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Add") { save() }
                        .disabled(!isFormValid)
                }
            }
            .onAppear {
                if let device = editingDevice {
                    name = device.name
                    macAddress = device.formattedMAC
                    ipAddress = device.ipAddress
                    broadcastAddress = device.broadcastAddress
                    port = String(device.port)
                }
            }
        }
        .frame(minWidth: 400, minHeight: 320)
    }

    // MARK: - Validation

    private var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            && isValidMAC(macAddress)
            && isValidIP(ipAddress)
            && isValidIP(broadcastAddress)
            && UInt16(port) != nil
    }

    private func isValidMAC(_ mac: String) -> Bool {
        let hex = mac
            .replacingOccurrences(of: ":", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")
        return hex.count == 12 && hex.allSatisfy(\.isHexDigit)
    }

    private func isValidIP(_ ip: String) -> Bool {
        let parts = ip.split(separator: ".")
        guard parts.count == 4 else { return false }
        return parts.allSatisfy { Int($0).map { (0...255).contains($0) } ?? false }
    }

    // MARK: - Save

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        let portValue = UInt16(port) ?? 9

        if var device = editingDevice {
            device.name = trimmedName
            device.macAddress = macAddress
            device.ipAddress = ipAddress
            device.broadcastAddress = broadcastAddress
            device.port = portValue
            store.updateDevice(device)
        } else {
            let device = Device(
                name: trimmedName,
                macAddress: macAddress,
                ipAddress: ipAddress,
                port: portValue,
                broadcastAddress: broadcastAddress
            )
            store.addDevice(device)
        }

        dismiss()
    }
}

#Preview {
    AddDeviceView()
        .environment(DeviceStore())
}
