import SwiftUI

struct ContentView: View {
    @Environment(DeviceStore.self) private var store
    @State private var selectedDeviceID: Device.ID?
    @State private var showAddDevice = false

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 350)
        } detail: {
            detail
        }
        .sheet(isPresented: $showAddDevice) {
            AddDeviceView()
        }
    }

    // MARK: - Sidebar

    @ViewBuilder
    private var sidebar: some View {
        if store.devices.isEmpty {
            ContentUnavailableView {
                Label("No Devices", systemImage: "desktopcomputer")
            } description: {
                Text("Add your first computer to wake it remotely.")
            } actions: {
                Button("Add Device") { showAddDevice = true }
                    .buttonStyle(.borderedProminent)
            }
            .navigationTitle("Wake On LAN")
            .toolbar { toolbarItems }
        } else {
            List(selection: $selectedDeviceID) {
                ForEach(store.devices) { device in
                    DeviceRow(device: device, status: store.status(for: device))
                        .tag(device.id)
                        .contextMenu {
                            Button("Wake") { store.wake(device) }
                            Button("Refresh Status") { store.checkStatus(for: device) }
                            Divider()
                            Button("Delete", role: .destructive) { store.removeDevice(device) }
                        }
                }
                .onDelete(perform: store.removeDevices(at:))
            }
            .navigationTitle("Wake On LAN")
            .toolbar { toolbarItems }
        }
    }

    @ToolbarContentBuilder
    private var toolbarItems: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button { showAddDevice = true } label: {
                Image(systemName: "plus")
            }
        }
        ToolbarItem(placement: .automatic) {
            Button { store.refreshAllStatuses() } label: {
                Image(systemName: "arrow.clockwise")
            }
            .disabled(store.devices.isEmpty)
        }
    }

    // MARK: - Detail

    @ViewBuilder
    private var detail: some View {
        if let id = selectedDeviceID,
           let device = store.devices.first(where: { $0.id == id }) {
            DeviceDetailView(device: device)
        } else {
            ContentUnavailableView {
                Label("Select a Device", systemImage: "desktopcomputer")
            } description: {
                Text("Choose a device from the sidebar to view details and send a wake signal.")
            }
        }
    }
}

// MARK: - Device Row

struct DeviceRow: View {
    let device: Device
    let status: DeviceStatus

    var body: some View {
        HStack(spacing: 12) {
            StatusDot(status: status)

            VStack(alignment: .leading, spacing: 2) {
                Text(device.name)
                    .fontWeight(.medium)
                Text(device.formattedMAC)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospaced()
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Status Dot

struct StatusDot: View {
    let status: DeviceStatus
    @State private var pulse = false

    var body: some View {
        ZStack {
            if status == .online {
                Circle()
                    .fill(color.opacity(0.3))
                    .frame(width: 16, height: 16)
                    .scaleEffect(pulse ? 1.8 : 1.0)
                    .opacity(pulse ? 0 : 0.6)
            }

            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
        }
        .frame(width: 20, height: 20)
        .animation(
            status == .online
                ? .easeOut(duration: 1.5).repeatForever(autoreverses: false)
                : .default,
            value: pulse
        )
        .onChange(of: status) { _, newStatus in
            pulse = newStatus == .online
        }
        .onAppear {
            pulse = status == .online
        }
    }

    private var color: Color {
        switch status {
        case .online: .green
        case .offline: .red
        case .checking: .orange
        case .unknown: .gray
        }
    }
}

#Preview {
    ContentView()
        .environment(DeviceStore())
}
