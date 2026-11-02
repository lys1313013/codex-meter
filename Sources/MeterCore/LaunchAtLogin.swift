import Combine
import Foundation
import ServiceManagement

@MainActor
public protocol LaunchAtLoginService {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() async throws
}

extension SMAppService: LaunchAtLoginService {}

@MainActor
public final class LaunchAtLogin: ObservableObject {
    @Published public private(set) var status: SMAppService.Status = .notRegistered
    @Published public private(set) var isUpdating = false
    @Published public var errorMessage: String?

    private let service: any LaunchAtLoginService
    public let isAvailable: Bool

    public convenience init() {
        self.init(service: SMAppService.mainApp,
                  isAvailable: Bundle.main.bundleURL.pathExtension == "app"
                    && Bundle.main.bundleIdentifier != nil)
    }

    public init(service: any LaunchAtLoginService, isAvailable: Bool) {
        self.service = service
        self.isAvailable = isAvailable
        refreshStatus()
    }

    public var isEnabled: Bool { status == .enabled }
    public var needsApproval: Bool { status == .requiresApproval }
    // A pending registration can still be switched off and unregistered.
    public var isRequested: Bool { isEnabled || needsApproval }

    public var detail: String {
        if !isAvailable {
            return "请打开打包后的 Codex Meter.app，再设置开机自启动。"
        }
        switch status {
        case .enabled:
            return "已开启，下次登录 Mac 时自动启动，无需手动添加登录项。"
        case .requiresApproval:
            return "已登记，但 macOS 要求你在系统登录项中授权，当前尚未生效；也可关闭开关取消登记。"
        case .notFound:
            return "登录 Mac 时自动启动。建议先将应用放入“应用程序”，再开启此选项。"
        default:
            return "开启后自动设置登录启动，无需手动添加系统登录项。"
        }
    }

    public func refreshStatus() {
        // The system is the source of truth, including changes made in System Settings.
        status = isAvailable ? service.status : .notFound
    }

    public func setEnabled(_ enabled: Bool) async {
        guard isAvailable, !isUpdating else { return }
        errorMessage = nil
        refreshStatus()
        guard enabled != isRequested else { return }
        isUpdating = true
        defer {
            refreshStatus()
            isUpdating = false
        }
        do {
            if enabled {
                try service.register()
            } else {
                try await service.unregister()
            }
        } catch {
            errorMessage = "无法\(enabled ? "开启" : "关闭")开机自启动：\(error.localizedDescription)"
        }
    }

    public func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
