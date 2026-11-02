import Foundation
import ServiceManagement
import MeterCore

@MainActor
private final class LoginItemFixture: LaunchAtLoginService {
    var status: SMAppService.Status = .notRegistered
    var registeredStatus: SMAppService.Status = .enabled
    var registerError: Error?
    var unregisterError: Error?
    var registrations = 0
    var unregistrations = 0

    func register() throws {
        registrations += 1
        if let registerError { throw registerError }
        status = registeredStatus
    }

    func unregister() async throws {
        unregistrations += 1
        if let unregisterError { throw unregisterError }
        status = .notRegistered
    }
}

@MainActor
func checkLaunchAtLogin() async {
    // All login-item changes use a fixture; never modify the machine's login items.
    let service = LoginItemFixture()
    let startup = LaunchAtLogin(service: service, isAvailable: true)
    check(!startup.isRequested && !startup.isEnabled, "launch at login starts off when unregistered")
    await startup.setEnabled(true)
    check(service.registrations == 1 && startup.isEnabled, "one enable action registers launch at login automatically")
    check(startup.detail.contains("已开启"), "successful registration explicitly confirms automatic startup")
    await startup.setEnabled(true)
    check(service.registrations == 1, "enabling an active login item does not register it again")

    // The system remains authoritative when consent changes outside the app.
    service.status = .requiresApproval
    startup.refreshStatus()
    check(startup.isRequested && startup.needsApproval && !startup.isEnabled,
          "pending approval stays cancellable without claiming startup is active")
    await startup.setEnabled(true)
    check(service.registrations == 1, "pending approval does not trigger duplicate registration")
    service.unregisterError = CocoaError(.fileWriteNoPermission)
    await startup.setEnabled(false)
    check(startup.errorMessage != nil && startup.needsApproval && !startup.isUpdating,
          "failed cancellation retains the real registration state and reports an error")
    service.unregisterError = nil
    await startup.setEnabled(false)
    check(service.unregistrations == 2 && !startup.isRequested && startup.errorMessage == nil,
          "pending login item can be disabled and a successful retry clears the error")

    service.registeredStatus = .requiresApproval
    await startup.setEnabled(true)
    check(startup.needsApproval && startup.isRequested && !startup.isEnabled,
          "registration requiring approval is not reported as successful automatic startup")
    service.status = .enabled
    startup.refreshStatus()
    check(startup.isEnabled && !startup.needsApproval, "system approval is reflected when the app refreshes")
    await startup.setEnabled(false)
    check(!startup.isRequested && service.unregistrations == 3, "disabling an active login item unregisters it")

    service.registerError = CocoaError(.fileWriteNoPermission)
    await startup.setEnabled(true)
    check(!startup.isRequested && startup.errorMessage != nil && !startup.isUpdating,
          "registration failure leaves the switch off and reports the error")
    service.registerError = nil
    service.registeredStatus = .enabled
    service.status = .notFound
    startup.refreshStatus()
    await startup.setEnabled(true)
    check(startup.isEnabled && startup.errorMessage == nil, "registration can recover from a missing login item")

    let unavailableService = LoginItemFixture()
    let unavailable = LaunchAtLogin(service: unavailableService, isAvailable: false)
    await unavailable.setEnabled(true)
    check(!unavailable.isRequested && unavailableService.registrations == 0,
          "unbundled development runs never register a login item")
}
