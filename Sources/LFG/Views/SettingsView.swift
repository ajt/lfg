import ServiceManagement
import SwiftUI

struct SettingsView: View {
  @Bindable var store: ReviewStore
  let updater: AppUpdater

  @State private var draftToken = ""
  @State private var launchesAtLogin = SMAppService.mainApp.status == .enabled
  @State private var loginItemError: String?
  @State private var sounds = SoundLibrary.installed()
  @State private var checksForUpdates = false

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      VStack(alignment: .leading, spacing: 8) {
        Text("GitHub token")
          .font(.subheadline.weight(.semibold))

        Label(tokenStatus, systemImage: tokenSymbol)
          .font(.callout)
          .foregroundStyle(store.tokenSource == nil ? .orange : .secondary)

        HStack {
          SecureField("Personal access token", text: $draftToken)
            .textFieldStyle(.roundedBorder)
            .onSubmit(saveToken)
          Button("Save", action: saveToken)
            .disabled(draftToken.trimmingCharacters(in: .whitespaces).isEmpty)
        }

        Text("Needs the repo scope. Stored in your keychain. Leave it empty to use the gh CLI's token.")
          .font(.caption)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)

        if store.tokenSource == .keychain {
          Button("Remove Saved Token", role: .destructive) {
            Task { await store.removeSavedToken() }
          }
          .buttonStyle(.link)
          .font(.caption)
        }
      }

      Divider()

      if !store.canNotify {
        VStack(alignment: .leading, spacing: 6) {
          Label("Notifications are turned off for LFG", systemImage: "bell.slash.fill")
            .font(.callout)
            .foregroundStyle(.orange)
          Button("Open Notification Settings", action: openNotificationSettings)
            .buttonStyle(.link)
            .font(.caption)
        }

        Divider()
      }

      VStack(alignment: .leading, spacing: 10) {
        Toggle("Include requests to my teams", isOn: $store.includesTeamRequests)
        Toggle("Play a sound for new requests", isOn: $store.playsSound)

        HStack {
          Picker("Sound", selection: $store.alertSound) {
            Text("Default").tag(AlertSound.systemDefault)
            Divider()
            ForEach(pickerSounds, id: \.self) { sound in
              Text(verbatim: label(for: sound)).tag(sound)
            }
          }
          .onChange(of: store.alertSound) { preview(store.alertSound) }

          Button("Add…", action: addSound)
            .help("Add an AIFF, WAV or CAF file up to 30 seconds long")
        }
        .disabled(!store.playsSound)

        Toggle("Launch at login", isOn: $launchesAtLogin)
          .onChange(of: launchesAtLogin) { updateLoginItem() }

        if let loginItemError {
          Text(loginItemError)
            .font(.caption)
            .foregroundStyle(.orange)
            .fixedSize(horizontal: false, vertical: true)
        }

        Toggle("Check for updates automatically", isOn: $checksForUpdates)
          .onChange(of: checksForUpdates) { updater.checksAutomatically = checksForUpdates }
      }
      .toggleStyle(.switch)
      .controlSize(.small)
    }
    .padding(16)
    .onAppear { checksForUpdates = updater.checksAutomatically }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private var tokenStatus: LocalizedStringKey {
    let account = store.viewer.map { " as @\($0)" } ?? ""
    return switch store.tokenSource {
    case .keychain: "Using your saved token\(account)"
    case .githubCLI: "Using the gh CLI's token\(account)"
    case nil: "No token found"
    }
  }

  private var tokenSymbol: String {
    store.tokenSource == nil ? "exclamationmark.triangle.fill" : "checkmark.circle.fill"
  }

  private func openNotificationSettings() {
    let link = "x-apple.systempreferences:com.apple.Notifications-Settings.extension"
    guard let url = URL(string: link) else { return }
    NSWorkspace.shared.open(url)
  }

  /// The installed sounds, plus the current choice if its file has since been removed.
  private var pickerSounds: [AlertSound] {
    if store.alertSound == .systemDefault || sounds.contains(store.alertSound) {
      sounds
    } else {
      [store.alertSound] + sounds
    }
  }

  /// The sound's name, with its extension when the bare name would be ambiguous.
  private func label(for sound: AlertSound) -> String {
    let isAmbiguous =
      sound.title == AlertSound.systemDefault.title
      || pickerSounds.count { $0.title == sound.title } > 1
    return if isAmbiguous, let fileName = sound.storedName {
      fileName
    } else {
      sound.title
    }
  }

  /// Plays a chosen sound file so the user hears what they picked. The system default
  /// can only be played by a notification, so it has no preview.
  private func preview(_ sound: AlertSound) {
    guard sound != .systemDefault else { return }
    SoundLibrary.play(sound)
  }

  /// Lets the user pick their own sound file and adds it to LFG's sounds.
  private func addSound() {
    let panel = NSOpenPanel()
    panel.title = "Add a Notification Sound"
    panel.prompt = "Add"
    panel.allowedContentTypes = SoundLibrary.contentTypes
    panel.allowsMultipleSelection = false
    guard panel.runModal() == .OK, let file = panel.url else { return }

    do {
      let sound = try SoundLibrary.importSound(file)
      sounds = SoundLibrary.installed()
      store.alertSound = sound
    } catch {
      // An alert rather than text in this view: the popover may have closed behind the
      // file picker, and the reason the file was turned down still has to be seen.
      let alert = NSAlert()
      alert.alertStyle = .warning
      alert.messageText = "Couldn't add that sound"
      alert.informativeText = error.localizedDescription
      NSApp.activate(ignoringOtherApps: true)
      alert.runModal()
    }
  }

  private func saveToken() {
    let token = draftToken
    draftToken = ""
    Task { await store.saveToken(token) }
  }

  private func updateLoginItem() {
    let service = SMAppService.mainApp
    guard launchesAtLogin != (service.status == .enabled) else { return }
    do {
      if launchesAtLogin {
        try service.register()
      } else {
        try service.unregister()
      }
      loginItemError = nil
    } catch {
      loginItemError = "Couldn't change the login item: \(error.localizedDescription)"
      launchesAtLogin = service.status == .enabled
    }
  }
}
