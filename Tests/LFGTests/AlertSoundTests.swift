import Foundation
import Testing

@testable import LFG

struct AlertSoundTests {
  @Test
  func `no stored name means the system default`() {
    #expect(AlertSound(storedName: nil) == .systemDefault)
    #expect(AlertSound(storedName: "") == .systemDefault)
    #expect(AlertSound.systemDefault.storedName == nil)
  }

  @Test
  func `a named sound round-trips through its stored name`() {
    let sound = AlertSound(storedName: "Glass.aiff")

    #expect(sound == .named("Glass.aiff"))
    #expect(sound.storedName == "Glass.aiff")
  }

  @Test
  func `titles drop the file extension`() {
    #expect(AlertSound.named("Glass.aiff").title == "Glass")
    #expect(AlertSound.named("my.custom.sound.wav").title == "my.custom.sound")
    #expect(AlertSound.named("Plain").title == "Plain")
    #expect(AlertSound.systemDefault.title == "Default")
  }

  @Test
  func `the library lists only sound files, sorted, without duplicates`() throws {
    let user = try temporaryFolder(containing: ["Zap.wav", "Glass.aiff", "notes.txt"])
    let system = try temporaryFolder(containing: ["Glass.aiff", "Basso.aiff"])

    let sounds = SoundLibrary.installed(in: [user, system])

    #expect(sounds == [.named("Basso.aiff"), .named("Glass.aiff"), .named("Zap.wav")])
  }

  @Test
  func `the library hides its own staged copies`() throws {
    let folder = try temporaryFolder(containing: ["Glass.aiff", "LFG Alert - Glass.aiff"])

    #expect(SoundLibrary.installed(in: [folder]) == [.named("Glass.aiff")])
  }

  @Test
  func `importing a sound copies it into the import folder`() throws {
    let destination = try temporaryFolder(containing: [])

    let sound = try SoundLibrary.importSound(systemSound, into: destination)

    #expect(sound == .named("Glass.aiff"))
    #expect(FileManager.default.fileExists(atPath: destination.appending(path: "Glass.aiff").path))
  }

  @Test
  func `importing again replaces the earlier import of the same name`() throws {
    let destination = try temporaryFolder(containing: ["Glass.aiff"])

    _ = try SoundLibrary.importSound(systemSound, into: destination)

    let imported = try Data(contentsOf: destination.appending(path: "Glass.aiff"))
    #expect(imported == (try Data(contentsOf: systemSound)))
  }

  @Test
  func `importing a file that is not audio is refused`() throws {
    let source = try temporaryFolder(containing: ["Empty.wav"]).appending(path: "Empty.wav")
    let destination = try temporaryFolder(containing: [])

    #expect(throws: SoundLibrary.ImportError.self) {
      try SoundLibrary.importSound(source, into: destination)
    }
    #expect(try FileManager.default.contentsOfDirectory(atPath: destination.path).isEmpty)
  }

  @Test
  func `staging copies under an LFG name and leaves other sounds alone`() throws {
    let sources = try temporaryFolder(containing: ["Ding.wav"])
    let sounds = try temporaryFolder(containing: ["Ding.wav", "LFG Alert - Old.aiff"])
    try Data("theirs".utf8).write(to: sounds.appending(path: "Ding.wav"))

    let stagedName = SoundLibrary.stage("Ding.wav", from: [sources], into: sounds)

    #expect(stagedName == "LFG Alert - Ding.wav")
    let contents = try FileManager.default.contentsOfDirectory(atPath: sounds.path).sorted()
    #expect(contents == ["Ding.wav", "LFG Alert - Ding.wav"])
    #expect(try Data(contentsOf: sounds.appending(path: "Ding.wav")) == Data("theirs".utf8))
  }

  @Test
  func `staging a sound whose file is gone returns nothing`() throws {
    let empty = try temporaryFolder(containing: [])

    #expect(SoundLibrary.stage("Gone.wav", from: [empty], into: empty) == nil)
  }

  private var systemSound: URL {
    URL(filePath: "/System/Library/Sounds/Glass.aiff")
  }

  private func temporaryFolder(containing fileNames: [String]) throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    for fileName in fileNames {
      try Data().write(to: folder.appending(path: fileName))
    }
    return folder
  }
}
