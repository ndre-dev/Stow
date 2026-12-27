// The Settings window: what Stow does by itself, and the command line tool.

import AppKit
import SwiftUI

@MainActor
@Observable
final class Settings {
    private(set) var opensAtLogin = LoginItem.isOn
    private(set) var loginProblem: String?
    private(set) var hasCommand: Bool
    private(set) var hasShortName: Bool
    private(set) var otherStow: String?          // another program that has the short name
    private(set) var needsPath = false           // the terminal does not look in ~/.local/bin
    private(set) var commandProblem: String?
    var notifies: Bool {
        didSet {
            defaults.set(notifies, forKey: Self.notifiesKey)
            if notifies { onNotify() }
        }
    }

    static let notifiesKey = "notifies"
    let log: URL
    @ObservationIgnored let tool: CommandTool
    @ObservationIgnored var onCommand: (Bool) -> Void = { _ in }     // starts or stops the server
    @ObservationIgnored var onNotify: () -> Void = {}                // asks macOS the first time
    @ObservationIgnored private let defaults: UserDefaults

    init(tool: CommandTool, log: URL, defaults: UserDefaults = .standard) {
        self.tool = tool
        self.log = log
        self.defaults = defaults
        notifies = defaults.object(forKey: Self.notifiesKey) as? Bool ?? true
        hasCommand = tool.isInstalled
        hasShortName = tool.hasShortName
    }

    // System Settings and other programs can change all of this.
    func refresh() {
        opensAtLogin = LoginItem.isOn
        checkCommand()
        hasShortName = tool.hasShortName
        otherStow = tool.otherStow
        needsPath = !tool.isOnPath
    }

    // The command can go away without Settings. Then Stow stops listening for it.
    func checkCommand() {
        let now = tool.isInstalled
        guard now != hasCommand else { return }
        hasCommand = now
        onCommand(now)
    }

    func setLogin(_ on: Bool) {
        do {
            try LoginItem.set(on)
            loginProblem = nil
        } catch {
            loginProblem = "macOS did not change this. \(error.localizedDescription)"
        }
        opensAtLogin = LoginItem.isOn
    }

    func setCommand(_ on: Bool) {
        commandProblem = nil
        if on {
            do { try tool.install(shortName: false) } catch { commandProblem = error.localizedDescription }
        } else { tool.remove() }
        hasCommand = tool.isInstalled
        hasShortName = tool.hasShortName
        onCommand(hasCommand)
    }

    func commandFailed() { commandProblem = "Stow can't answer the command now. Quit Stow and open it again." }

    func setShortName(_ on: Bool) {
        do { try tool.install(shortName: on) } catch { commandProblem = error.localizedDescription }
        hasShortName = tool.hasShortName
    }
}

struct SettingsView: View {
    @Bindable var settings: Settings

    var body: some View {
        Form {
            Section {
                Toggle("Open Stow at login", isOn: Binding(get: { settings.opensAtLogin }, set: settings.setLogin))
                Toggle("Notify me when auto-sort moves files", isOn: $settings.notifies)
            } footer: {
                Note(settings.loginProblem ?? (LoginItem.needsApproval ? "Allow Stow in System Settings, under Login Items."
                    : "Auto-sort works only while Stow is open. You can close its window."))
            }
            Section {
                Toggle("Install the stowctl command", isOn: Binding(get: { settings.hasCommand }, set: settings.setCommand))
                Toggle("Add the short name stow", isOn: Binding(get: { settings.hasShortName }, set: settings.setShortName))
                    .disabled(!settings.hasCommand || settings.otherStow != nil)
                if settings.hasCommand, settings.needsPath {
                    LabeledContent("Add this line to ~/.zshrc") {
                        Text(verbatim: "export PATH=\"$HOME/.local/bin:$PATH\"").font(.callout.monospaced()).textSelection(.enabled)
                    }
                }
            } header: {
                Text("Command line")
            } footer: {
                Note(settings.commandProblem ?? (settings.otherStow.map { "Another program is already named stow: \($0)" }
                    ?? "Terminal, Claude and Codex can use it to ask Stow to sort. An agent sees the names of your files, and can ask what is in them. It sends what it sees to its own service."))
            }
            Section {
                LabeledContent("Everything Stow did") {
                    Button("Show Log in Finder") { NSWorkspace.shared.activateFileViewerSelecting([settings.log]) }
                        .disabled(!FileManager.default.fileExists(atPath: settings.log.path))
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { settings.refresh() }
    }
}

// The small text under a group of settings.
struct Note: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.subheadline).foregroundStyle(Token.muted).fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

@MainActor
func makeSettingsWindow(_ settings: Settings) -> NSWindow { makePanel("Stow Settings", SettingsView(settings: settings)) }
