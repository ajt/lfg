import AppKit
import UniformTypeIdentifiers

/// The sounds LFG can play for a notification: the ones installed on the Mac, plus any the
/// user has added.
enum SoundLibrary {
  enum ImportError: LocalizedError {
    case unreadable
    case tooLong

    var errorDescription: String? {
      switch self {
      case .unreadable: "macOS can't play that file."
      case .tooLong: "Notification sounds have to be 30 seconds or shorter."
      }
    }
  }

  /// Formats the notification system accepts.
  static let contentTypes = [UTType.aiff, .wav, UTType("com.apple.coreaudio-format")].compactMap(\.self)

  /// Every available sound, sorted by name. When two folders hold the same file name,
  /// the earlier folder wins, matching `file(for:in:)`.
  static func installed(in folders: [URL] = sourceFolders) -> [AlertSound] {
    let fileNames = folders.flatMap { folder in
      (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
    }
    return Set(fileNames.filter { isSoundFile($0) && !$0.hasPrefix(stagedPrefix) })
      .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
      .map(AlertSound.named)
  }

  /// Checks that a file the user picked will work as a notification sound, then copies it
  /// into LFG's own folder. Nothing outside that folder is touched.
  static func importSound(_ source: URL, into folder: URL = importFolder) throws -> AlertSound {
    guard let sound = NSSound(contentsOf: source, byReference: true), sound.duration > 0 else {
      throw ImportError.unreadable
    }
    guard sound.duration <= 30 else {
      throw ImportError.tooLong
    }

    let fileManager = FileManager.default
    let destination = folder.appending(path: source.lastPathComponent)
    try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)

    if source.standardizedFileURL != destination.standardizedFileURL {
      // Copy beside the destination first, so an earlier import with the same name
      // survives if the copy fails.
      let incoming = folder.appending(path: ".incoming-\(UUID().uuidString)")
      try fileManager.copyItem(at: source, to: incoming)
      _ = try fileManager.replaceItemAt(destination, withItemAt: incoming)
    }
    return .named(source.lastPathComponent)
  }

  /// Puts a copy of the sound where macOS looks for an app's notification sounds, and
  /// returns the name to give the notification. Returns nil if the sound's file is gone.
  ///
  /// The copy has an LFG-specific name, so it never collides with a sound the user or
  /// another app put there, and copies left over from earlier choices are removed.
  static func stage(
    _ fileName: String,
    from folders: [URL] = sourceFolders,
    into folder: URL = userFolder
  ) -> String? {
    guard let source = file(for: fileName, in: folders) else { return nil }

    let fileManager = FileManager.default
    let stagedName = stagedPrefix + fileName
    let destination = folder.appending(path: stagedName)
    do {
      try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
      if !fileManager.fileExists(atPath: destination.path) {
        try fileManager.copyItem(at: source, to: destination)
      }
    } catch {
      return nil
    }

    let leftovers = ((try? fileManager.contentsOfDirectory(atPath: folder.path)) ?? [])
      .filter { $0.hasPrefix(stagedPrefix) && $0 != stagedName }
    for leftover in leftovers {
      try? fileManager.removeItem(at: folder.appending(path: leftover))
    }
    return stagedName
  }

  /// Plays a sound immediately, for previews and for when notifications are switched off.
  /// Falls back to the Mac's alert sound, so a missing file is never silent.
  @MainActor
  static func play(_ sound: AlertSound) {
    switch sound {
    case .systemDefault:
      NSSound.beep()
    case .named(let fileName):
      let player = file(for: fileName, in: sourceFolders).flatMap {
        NSSound(contentsOf: $0, byReference: true)
      }
      if player?.play() != true {
        NSSound.beep()
      }
    }
  }

  /// Where macOS looks for an app's notification sounds.
  static var userFolder: URL {
    URL.libraryDirectory.appending(path: "Sounds")
  }

  /// Where sounds the user adds are kept.
  static var importFolder: URL {
    URL.applicationSupportDirectory.appending(path: "LFG/Sounds")
  }

  // MARK: - Private

  private static let stagedPrefix = "LFG Alert - "

  private static var sourceFolders: [URL] {
    [
      importFolder,
      userFolder,
      URL(filePath: "/Library/Sounds"),
      URL(filePath: "/System/Library/Sounds"),
    ]
  }

  private static func file(for fileName: String, in folders: [URL]) -> URL? {
    folders.lazy
      .map { $0.appending(path: fileName) }
      .first { FileManager.default.fileExists(atPath: $0.path) }
  }

  private static func isSoundFile(_ fileName: String) -> Bool {
    guard let type = UTType(filenameExtension: (fileName as NSString).pathExtension) else {
      return false
    }
    return contentTypes.contains { type.conforms(to: $0) }
  }
}
