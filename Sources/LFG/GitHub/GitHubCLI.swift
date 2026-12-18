import Foundation

/// Borrows the token the `gh` CLI is already signed in with, so there is nothing to set up
/// on a machine where `gh auth login` has been run.
enum GitHubCLI {
  /// Blocks while `gh` runs. Call it off the main actor.
  static func token() -> String? {
    guard let executable = candidatePaths.first(where: FileManager.default.isExecutableFile) else {
      return nil
    }

    let process = Process()
    let output = Pipe()
    process.executableURL = URL(filePath: executable)
    process.arguments = ["auth", "token", "--hostname", "github.com"]
    process.standardOutput = output
    process.standardError = FileHandle.nullDevice

    do {
      try process.run()
    } catch {
      return nil
    }
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()

    guard process.terminationStatus == 0 else { return nil }
    let token = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    return token.isEmpty ? nil : token
  }

  /// Apps launched from Finder don't inherit the shell's PATH, so look in the usual places.
  private static var candidatePaths: [String] {
    [
      "/opt/homebrew/bin/gh",
      "/usr/local/bin/gh",
      "/usr/bin/gh",
      NSHomeDirectory() + "/.local/bin/gh",
    ]
  }
}
