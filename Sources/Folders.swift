// The folders Stow sorts into, and the rules for files that need no model.

import Foundation
import UniformTypeIdentifiers

struct Folder: Codable, Equatable, Sendable {
    let name: String
    let description: String
    var imagesOnly: Bool?     // true keeps text files out, which suits a photo folder
    // True for a folder that was already in the place, and that you chose.
    var isYours: Bool?

    var isUsable: Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed == name && !name.hasPrefix(".")
            && !name.contains("/") && !name.contains(":") && name != noFolder
    }
}

extension [Folder] {
    func named(_ name: String) -> Folder? { first { $0.name.lowercased() == name.lowercased() } }

    // Yours come first. One with the name of a shared folder takes its place here.
    // One that is gone still does, or Stow would make it again without a word.
    func with(yours: [Folder], isThere: (Folder) -> Bool = { _ in true }) -> [Folder] {
        yours.filter(isThere) + filter { yours.named($0.name) == nil }
    }

    // Every folder a file can go to, also the ones that need no model.
    var destinations: [String] { map(\.name) + ruleFolderNames.filter { named($0) == nil } }
}

let noFolder = "None of these"

let defaultFolders = [
    Folder(name: "Money", description: "bills, invoices, receipts, payslips, bank and tax papers"),
    Folder(name: "Home", description: "tenancy, repairs, utilities, insurance, furniture"),
    Folder(name: "Work", description: "client briefs, contracts, project specs, meeting notes, CVs"),
    Folder(name: "Legal", description: "claims, court papers, solicitor letters, formal complaints and disputes"),
    Folder(name: "Code", description: "source code, technical documentation, error logs, screenshots of code or a terminal"),
    Folder(name: "Design", description: "mockups, logos, screenshots of an app or website design"),
    Folder(name: "Photos", description: "camera photos of people, places, pets or food", imagesOnly: true),
]

func saveFolders(_ folders: [Folder], to url: URL) throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
    try encoder.encode(folders).write(to: url, options: .atomic)
}

// Reads the folder list, and writes the default one the first time.
func loadFolders(from url: URL) throws -> [Folder] {
    guard FileManager.default.fileExists(atPath: url.path) else {
        try saveFolders(defaultFolders, to: url)
        return defaultFolders
    }
    var seen: Set<String> = []
    return try JSONDecoder().decode([Folder].self, from: Data(contentsOf: url))
        .filter { $0.isUsable && seen.insert($0.name.lowercased()).inserted }
}

private let rules: [(folder: String, extensions: Set<String>)] = [
    ("Videos", ["mp4", "mov", "m4v", "mkv", "avi", "webm"]),
    ("Audio", ["mp3", "m4a", "wav", "aiff", "aif", "flac", "ogg"]),
    ("Installers and archives", ["dmg", "pkg", "xpi", "iso", "zip", "rar", "7z", "tar", "gz", "tgz", "bz2", "xz"]),
]

// Files that are code whatever they say. This rule applies only while the
// folder list has a Code folder.
private let codeExtensions: Set<String> = [
    "liquid", "js", "jsx", "mjs", "ts", "tsx", "vue", "svelte", "css", "scss", "py", "rb", "php",
    "swift", "go", "rs", "java", "kt", "c", "h", "cpp", "cs", "sh", "zsh", "sql",
]

// Names that a folder of yours can have for the same kind of file.
private let otherNames: [String: Set<String>] = [
    "Videos": ["video", "movies", "clips"], "Audio": ["sounds", "recordings"], "Installers and archives": ["installers"],
]

let ruleFolderNames = rules.map(\.folder)

// The folders for Broad: one for each kind of file. They need no model.
let kindFolders = ["Documents", "Pictures", "Videos and audio", "Code", "Installers and archives"]

// Nil for a kind that no folder is for, such as a font.
func kindFolder(for name: String) -> String? {
    let ext = (name as NSString).pathExtension.lowercased()
    if codeExtensions.contains(ext) { return "Code" }
    if let rule = rules.first(where: { $0.extensions.contains(ext) }) { return rule.folder == "Installers and archives" ? rule.folder : "Videos and audio" }
    guard let type = UTType(filenameExtension: ext) else { return nil }
    func isA(_ kinds: UTType...) -> Bool { kinds.contains(where: type.conforms) }
    if isA(.image) { return "Pictures" }
    if isA(.audiovisualContent) { return "Videos and audio" }
    if isA(.sourceCode) { return "Code" }
    if isA(.archive, .diskImage) { return "Installers and archives" }
    if isA(.text, .pdf, .compositeContent, .spreadsheet, .presentation, .emailMessage) || ["doc", "xls", "ppt", "pages", "numbers", "key"].contains(ext) { return "Documents" }
    return nil
}

func ruleFolder(for name: String, folders: [Folder]) -> String? {
    let ext = (name as NSString).pathExtension.lowercased()
    if codeExtensions.contains(ext) { return folders.named("Code")?.name }
    guard let rule = rules.first(where: { $0.extensions.contains(ext) }) else { return nil }
    let yours = folders.first { $0.isYours == true && otherNames[rule.folder]?.contains($0.name.lowercased()) == true }
    return folders.named(rule.folder)?.name ?? yours?.name ?? rule.folder
}
