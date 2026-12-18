/// The sound played when a new review request arrives.
enum AlertSound: Hashable, Sendable {
  /// The standard macOS notification sound.
  case systemDefault
  /// A sound file from one of the system's Sounds folders, by file name, e.g. `Glass.aiff`.
  case named(String)

  /// The form kept in preferences: nil for the default, otherwise the file name.
  init(storedName: String?) {
    self =
      if let storedName, !storedName.isEmpty {
        .named(storedName)
      } else {
        .systemDefault
      }
  }

  var storedName: String? {
    switch self {
    case .systemDefault: nil
    case .named(let fileName): fileName
    }
  }

  /// The name shown in the picker: the file name without its extension.
  var title: String {
    switch self {
    case .systemDefault:
      "Default"
    case .named(let fileName):
      // Drop the extension, keeping a name that is nothing but an extension.
      fileName.firstIndex(of: ".") == fileName.startIndex
        ? fileName
        : String(fileName[..<(fileName.lastIndex(of: ".") ?? fileName.endIndex)])
    }
  }
}
