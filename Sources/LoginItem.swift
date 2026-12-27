// Opens Stow when you log in, so that auto-sort keeps working after a restart.

import AppKit
import ServiceManagement

@MainActor
enum LoginItem {
    static var isOn: Bool { [.enabled, .requiresApproval].contains(SMAppService.mainApp.status) }
    static var needsApproval: Bool { SMAppService.mainApp.status == .requiresApproval }

    static func set(_ on: Bool) throws {
        if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
    }

    // True when macOS opened Stow at login. Ask during launch: the event is gone after it.
    static var openedStow: Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent, event.eventID == kAEOpenApplication else { return false }
        return event.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }
}
