import Combine
import Sparkle
import SwiftUI

/// New versions, through Sparkle. Once a day, if the user said yes at the
/// second launch (or in Settings), Sparkle reads the newest release's
/// appcast from GitHub; a newer version is offered in Sparkle's window, and
/// installing it replaces the app and opens it again, where the last
/// session waits as after any quit. Test runs (snapshots, scratch settings)
/// never look, and neither does a build without the public key: it could
/// verify nothing. `-updateFeed <url>` makes a test run read that appcast
/// once, silently, and log what it found.
@MainActor
final class Updates: ObservableObject {
    static let shared = Updates()

    private let controller: SPUStandardUpdaterController
    private let log = UpdatesLog()
    /// Check for Updates… is off while a check runs.
    @Published private(set) var canCheck = false
    @Published private(set) var checksAutomatically = false

    private init() {
        let key = Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String ?? ""
        let testFeed = UserDefaults.standard.string(forKey: Keys.updateFeed)
        log.feed = testFeed
        let starts = (!Settings.isScratch || testFeed != nil) && !key.isEmpty
        // Started here rather than by the controller, so a failure is logged
        // instead of only shown in an alert.
        controller = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: log, userDriverDelegate: nil)
        let updater = controller.updater
        updater.publisher(for: \.canCheckForUpdates).assign(to: &$canCheck)
        updater.publisher(for: \.automaticallyChecksForUpdates).assign(to: &$checksAutomatically)
        guard starts else {
            EventLog.write("updates\toff: \(key.isEmpty ? "no public key in this build" : "a test run")")
            return
        }
        do {
            try updater.start()
            EventLog.write("updates\tstarted, automatic checks \(updater.automaticallyChecksForUpdates ? "on" : "off")")
            if testFeed != nil { updater.checkForUpdateInformation() }
        } catch {
            EventLog.write("error\tupdates: \(error.localizedDescription)")
        }
    }

    func check() {
        EventLog.write("updates\tchecking, asked")
        controller.checkForUpdates(nil)
    }

    func setChecksAutomatically(_ on: Bool) {
        controller.updater.automaticallyChecksForUpdates = on
        EventLog.write("updates\tautomatic checks \(on ? "on" : "off")")
    }
}

/// What Sparkle found, in the event log; and the test feed, when there is one.
private final class UpdatesLog: NSObject, SPUUpdaterDelegate {
    var feed: String?

    func feedURLString(for updater: SPUUpdater) -> String? { feed }

    func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        EventLog.write("updates\tfound \(item.displayVersionString) (\(item.versionString))")
    }

    func updaterDidNotFindUpdate(_ updater: SPUUpdater, error: any Error) {
        EventLog.write("updates\tnone newer: \(error.localizedDescription)")
    }

    func updater(_ updater: SPUUpdater, didAbortWithError error: any Error) {
        guard (error as NSError).code != Int(SUError.noUpdateError.rawValue) else { return } // logged above
        EventLog.write("error\tupdates: \(error.localizedDescription)")
    }

    func updater(_ updater: SPUUpdater, willInstallUpdate item: SUAppcastItem) {
        EventLog.write("updates\tinstalling \(item.displayVersionString)")
    }
}

/// Check for Updates…, in the app menu and the menu bar's menu.
struct CheckForUpdatesButton: View {
    @ObservedObject private var updates = Updates.shared

    var body: some View {
        Button("Check for Updates…") { updates.check() }
            .disabled(!updates.canCheck)
    }
}

/// Settings' row for the daily check, with what it sends.
struct UpdatesSection: View {
    @ObservedObject private var updates = Updates.shared

    var body: some View {
        Section {
            Toggle(isOn: Binding(get: { updates.checksAutomatically }, set: updates.setChecksAutomatically)) {
                SettingLabel(title: "Check for updates automatically", symbol: "arrow.down.circle.fill", colour: 3)
            }
            LabeledContent(AboutSection.version) {
                CheckForUpdatesButton()
            }
        } header: {
            Text("Updates")
        } footer: {
            Text("Once a day B-Side asks GitHub whether a new version is out; the request says only which version asks. A new version is installed when you agree.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}
