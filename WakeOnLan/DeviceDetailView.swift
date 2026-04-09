import SwiftUI

struct DeviceDetailView: View {
    let device: Device
    @Environment(DeviceStore.self) private var store
    @State private var showEditSheet = false
    @State private var showDeleteAlert = false

    private var status: DeviceStatus {
        store.status(for: device)
    }

    private var wakeResult: DeviceStore.WakeResult? {
        store.wakeResult(for: device)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                statusHeader
                infoCard
                actionButtons

                if let result = wakeResult {
                    wakeResultBanner(result)
                }
            }
            .padding(40)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle(device.name)
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Menu {
                    Button { showEditSheet = true } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                    Divider()
                    Button(role: .destructive) { showDeleteAlert = true } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            AddDeviceView(editingDevice: device)
        }
        .alert("Delete Device", isPresented: $showDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                store.removeDevice(device)
            }
        } message: {
            Text("Are you sure you want to delete \"\(device.name)\"? This action cannot be undone.")
        }
    }

    // MARK: - Status Header

    private var statusHeader: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.12))
                    .frame(width: 100, height: 100)

                Image(systemName: "desktopcomputer")
                    .font(.system(size: 44))
                    .foregroundStyle(statusColor)
                    .symbolEffect(.pulse, isActive: status == .checking)
            }

            Text(statusText)
                .font(.title3)
                .foregroundStyle(statusColor)
                .fontWeight(.medium)
        }
    }

    // MARK: - Info Card (Liquid Glass)

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            infoRow(icon: "network", label: "MAC Address", value: device.formattedMAC)
            Divider().padding(.leading, 40)
            infoRow(icon: "globe", label: "IP Address", value: device.ipAddress)
            Divider().padding(.leading, 40)
            infoRow(icon: "antenna.radiowaves.left.and.right", label: "Broadcast", value: device.broadcastAddress)
            Divider().padding(.leading, 40)
            infoRow(icon: "number", label: "Port", value: "\(device.port)")
        }
        .padding(16)
        .frame(maxWidth: 420)
        .glassEffect(in: .rect(cornerRadius: 16))
    }

    private func infoRow(icon: String, label: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .monospaced()
            }

            Spacer()
        }
        .padding(.vertical, 8)
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: 16) {
            Button {
                store.wake(device)
            } label: {
                Label("Wake Up", systemImage: "power")
                    .frame(minWidth: 100)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .disabled(wakeResult == .sending)

            Button {
                store.checkStatus(for: device)
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.glass)
            .controlSize(.large)
            .disabled(status == .checking)
        }
    }

    // MARK: - Wake Result Banner

    private func wakeResultBanner(_ result: DeviceStore.WakeResult) -> some View {
        HStack(spacing: 8) {
            switch result {
            case .sending:
                ProgressView()
                    .controlSize(.small)
                Text("Sending magic packet...")
            case .sent:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Text("Magic packet sent successfully!")
            case .failed(let message):
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                Text(message)
            }
        }
        .font(.callout)
        .padding(12)
        .glassEffect(in: .rect(cornerRadius: 12))
    }

    // MARK: - Helpers

    private var statusColor: Color {
        switch status {
        case .online: .green
        case .offline: .red
        case .checking: .orange
        case .unknown: .gray
        }
    }

    private var statusText: String {
        switch status {
        case .online: "Online"
        case .offline: "Offline"
        case .checking: "Checking..."
        case .unknown: "Unknown"
        }
    }
}

#Preview {
    let store = DeviceStore()
    NavigationSplitView {
        Text("Sidebar")
    } detail: {
        DeviceDetailView(
            device: Device(name: "Gaming PC", macAddress: "AA:BB:CC:DD:EE:FF", ipAddress: "192.168.1.100")
        )
    }
    .environment(store)
}
