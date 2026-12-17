import AppKit
import ServiceManagement

struct HubState: Equatable {
    enum AICopyTarget: Equatable {
        case direct
    }

    let languageCode: String
    let deviceName: String
    let displayError: String?
    let screenRecording: Bool
    let accessibility: Bool
    let launchAtLogin: Bool
    let lockScreenAccess: Bool
    let connections: Int
    let directEnabled: Bool
    let directPort: UInt16
    let directToken: String
    let directInterfaces: [DirectNetworkInterface]
    let selectedDirectAddress: String
    let directError: String?
    let directCopied: Bool
    let aiCopiedTarget: AICopyTarget?
    let updaterState: AppUpdater.State
    let appVersion: String

    var directShareURL: String? {
        guard directEnabled, !directToken.isEmpty else { return nil }
        let ip = directInterfaces.first(where: { $0.address == selectedDirectAddress })?.address
            ?? directInterfaces.first?.address
        guard let ip else { return nil }
        return DirectNetwork.shareURL(ip: ip, port: directPort, token: directToken)
    }
}

@MainActor
final class HubViewModel {
    private let host: HostController
    let updater: AppUpdater

    var onChange: ((HubState) -> Void)?
    private var batchDepth = 0
    private var pendingChange = false

    var deviceName = "" {
        didSet { if deviceName != oldValue { notifyChange() } }
    }
    var displayError: String? {
        didSet { if displayError != oldValue { notifyChange() } }
    }
    var screenRecording = false {
        didSet { if screenRecording != oldValue { notifyChange() } }
    }
    var accessibility = false {
        didSet { if accessibility != oldValue { notifyChange() } }
    }
    var launchAtLogin = false {
        didSet { if launchAtLogin != oldValue { notifyChange() } }
    }
    var lockScreenAccess = false {
        didSet { if lockScreenAccess != oldValue { notifyChange() } }
    }
    var connections = 0 {
        didSet { if connections != oldValue { notifyChange() } }
    }
    var aiCopiedTarget: HubState.AICopyTarget? {
        didSet { if aiCopiedTarget != oldValue { notifyChange() } }
    }
    var directEnabled = false {
        didSet { if directEnabled != oldValue { notifyChange() } }
    }
    var directPort: UInt16 = DirectNetworkConfig.defaultPort {
        didSet { if directPort != oldValue { notifyChange() } }
    }
    var directToken = "" {
        didSet { if directToken != oldValue { notifyChange() } }
    }
    var directInterfaces: [DirectNetworkInterface] = [] {
        didSet { if directInterfaces != oldValue { notifyChange() } }
    }
    var selectedDirectAddress = "" {
        didSet { if selectedDirectAddress != oldValue { notifyChange() } }
    }
    var directError: String? {
        didSet { if directError != oldValue { notifyChange() } }
    }
    var directCopied = false {
        didSet { if directCopied != oldValue { notifyChange() } }
    }

    private var directInFlight = false
    private var desiredDirectEnabled: Bool?
    private var directCopyResetTask: Task<Void, Never>?
    private var aiCopyResetTask: Task<Void, Never>?

    var directShareURL: String? {
        guard directEnabled, !directToken.isEmpty else { return nil }
        let ip = directInterfaces.first(where: { $0.address == selectedDirectAddress })?.address
            ?? directInterfaces.first?.address
        guard let ip else { return nil }
        return DirectNetwork.shareURL(ip: ip, port: directPort, token: directToken)
    }

    init(host: HostController, updater: AppUpdater? = nil) {
        self.host = host
        self.updater = updater ?? .shared
        refreshLocal()
    }

    deinit {
        directCopyResetTask?.cancel()
        aiCopyResetTask?.cancel()
    }

    func makeState() -> HubState {
        HubState(
            languageCode: AppLanguage.shared.resolvedCode,
            deviceName: deviceName,
            displayError: displayError,
            screenRecording: screenRecording,
            accessibility: accessibility,
            launchAtLogin: launchAtLogin,
            lockScreenAccess: lockScreenAccess,
            connections: connections,
            directEnabled: directEnabled,
            directPort: directPort,
            directToken: directToken,
            directInterfaces: directInterfaces,
            selectedDirectAddress: selectedDirectAddress,
            directError: directError,
            directCopied: directCopied,
            aiCopiedTarget: aiCopiedTarget,
            updaterState: updater.state,
            appVersion: updater.currentVersion
        )
    }

    func notifyChange() {
        if batchDepth > 0 {
            pendingChange = true
            return
        }
        onChange?(makeState())
    }

    func performBatch(_ updates: () -> Void) {
        batchDepth += 1
        updates()
        batchDepth -= 1
        if batchDepth == 0 && pendingChange {
            pendingChange = false
            onChange?(makeState())
        }
    }

    func refreshLocal() {
        performBatch {
            deviceName = Host.current().localizedName ?? "Mac"
            displayError = host.displayError
            let perms = PlatformPermissions.status()
            screenRecording = perms["screen"] ?? false
            accessibility = perms["control"] ?? false
            launchAtLogin = SMAppService.mainApp.status == .enabled
            lockScreenAccess = PrivilegedDaemonService.isEnabled
            let prevConnections = connections
            connections = host.media.sessionCount
            if prevConnections == 0 && connections > 0 {
                updater.checkIfStale()
            }
            if !directInFlight {
                directEnabled = host.directConfig.enabled
            }
            directPort = host.directConfig.port
            directToken = host.directConfig.token
            directError = host.directError
            let ifaces = DirectNetwork.interfaces()
            directInterfaces = ifaces
            if !ifaces.contains(where: { $0.address == selectedDirectAddress }) {
                selectedDirectAddress = ifaces.first?.address ?? ""
            }
        }
    }

    func setDirectEnabled(_ enabled: Bool) {
        directEnabled = enabled
        desiredDirectEnabled = enabled
        guard !directInFlight else { return }
        directInFlight = true
        Task { [weak self] in
            guard let self else { return }
            defer {
                self.directInFlight = false
                self.refreshLocal()
            }
            while let target = self.desiredDirectEnabled {
                self.desiredDirectEnabled = nil
                do {
                    _ = try await self.host.updateDirect(enabled: target)
                    self.performBatch {
                        self.directPort = self.host.directConfig.port
                        self.directToken = self.host.directConfig.token
                        self.directError = self.host.directError
                    }
                } catch {
                    NSLog("TailRemote Direct Network: %@", error.localizedDescription)
                    self.directError = error.localizedDescription
                }
            }
        }
    }

    func rotateDirectToken() {
        Task { [weak self] in
            guard let self else { return }
            do {
                _ = try await self.host.updateDirect(rotateToken: true)
            } catch {
                NSLog("TailRemote Direct Network: %@", error.localizedDescription)
            }
            self.refreshLocal()
        }
    }

    func setDirectPort(_ port: UInt16) async -> String? {
        do {
            _ = try await host.updateDirect(port: port)
            refreshLocal()
            return nil
        } catch {
            refreshLocal()
            return error.localizedDescription
        }
    }

    func copyDirectURL() {
        guard let directShareURL else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(directShareURL, forType: .string)
        directCopied = true
        directCopyResetTask?.cancel()
        directCopyResetTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1.6))
            guard !Task.isCancelled, let self else { return }
            self.directCopied = false
        }
    }

    func copyTroubleshootingForAI(_ target: HubState.AICopyTarget) {
        switch target {
        case .direct:
            guard let err = directError else { return }
            let status = "enabled=\(directEnabled), port=\(directPort), interfaces=\(directInterfaces.count)"
            AITroubleshoot.copyPrompt(context: "Direct Network (port \(directPort))", error: err, status: status)
        }
        aiCopiedTarget = target
        aiCopyResetTask?.cancel()
        aiCopyResetTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled, let self else { return }
            if self.aiCopiedTarget == target {
                self.aiCopiedTarget = nil
            }
        }
    }

    func requestPermission(_ kind: String) {
        _ = PlatformPermissions.request(kind)
        refreshLocal()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        Task { [weak self] in
            guard let self else { return }
            do {
                if enabled { try SMAppService.mainApp.register() }
                else { try await SMAppService.mainApp.unregister() }
            } catch {
                NSLog("TailRemote login item: %@", error.localizedDescription)
            }
            self.refreshLocal()
        }
    }

    func setLockScreenAccess(_ enabled: Bool) {
        Task { [weak self] in
            guard let self else { return }
            do {
                try PrivilegedDaemonService.setEnabled(enabled)
            } catch {
                NSLog("TailRemote daemon: %@", error.localizedDescription)
            }
            self.refreshLocal()
        }
    }
}
