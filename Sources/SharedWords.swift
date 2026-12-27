// The folders for Specific: files whose names share a word go together, such as
// "Payslip Oct" and "Payslip Nov". The model is not used here. It names good
// folders, but it puts the same file in another one when the list changes.

import Foundation

struct WordGroup: Equatable {
    let name: String
    let files: [UInt64]
}

private let plainWords: Set<String> = [
    "a", "am", "an", "and", "at", "by", "co", "copy", "doc", "document", "download", "draft", "dsc", "edited", "export", "file", "final", "for", "from",
    "img", "in", "inc", "ltd", "new", "no", "of", "old", "on", "or", "page", "pm", "redacted", "signed", "the", "to", "untitled", "update", "updated", "version", "with",
    "january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december",
    "jan", "feb", "mar", "apr", "jun", "jul", "aug", "sep", "sept", "oct", "nov", "dec",
    "monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday", "spring", "summer", "autumn", "winter",
]

// Words that say what a file is, wherever they stand in its name.
private let kindWords: Set<String> = [
    "backup", "bill", "booking", "brief", "contract", "cv", "form", "guide", "image", "invoice", "letter", "logo", "mockup", "note", "payslip", "photo",
    "receipt", "recipe", "report", "resume", "screenshot", "signature", "statement", "template", "ticket", "translation",
]

// The largest group first, until no two files share a word. `not` has the words of
// the folder that they are in: "Design brief" says nothing new in Design.
func groupsByWord(_ files: [(id: UInt64, name: String)], not parent: String = "") -> [WordGroup] {
    let skipped = plainWords.union(words(parent).map(\.key))
    var left = files.map { (id: $0.id, words: words(($0.name as NSString).deletingPathExtension)) }
    var found: [WordGroup] = []
    while true {
        var uses: [String: [(file: Int, at: Int)]] = [:]
        for (index, file) in left.enumerated() {
            var seen: Set<String> = []
            for (at, word) in file.words.enumerated() where !skipped.contains(word.key) && seen.insert(word.key).inserted { uses[word.key, default: []].append((index, at)) }
        }
        // With as many files, a word for a kind wins, then the one nearer the end:
        // "Birch project brief" is a brief.
        func rank(_ key: String) -> (Int, Int, Double) {
            let own = uses[key]!
            return (own.count, kindWords.contains(key) ? 1 : 0, own.map { Double($0.at + 1) / Double(left[$0.file].words.count) }.reduce(0, +) / Double(own.count))
        }
        guard let best = uses.keys.filter({ uses[$0]!.count > 1 }).max(by: { a, b in rank(a) == rank(b) ? a > b : rank(a) < rank(b) }) else { return found }
        let own = uses[best]!
        // A word that all of them have beside it belongs to the name: "Solicitor letter".
        func beside(_ step: Int) -> Word? {
            let next = own.map { use in left[use.file].words.indices.contains(use.at + step) ? left[use.file].words[use.at + step] : nil }
            guard let first = next[0], !skipped.contains(first.key), next.allSatisfy({ $0?.key == first.key }) else { return nil }
            return first
        }
        let word = left[own[0].file].words[own[0].at]
        let isKind = kindWords.contains(best) || own.contains { $0.at == left[$0.file].words.count - 1 }
        let before = beside(-1), after = before == nil && !isKind ? beside(1) : nil
        let parts = [before?.title, after == nil && isKind ? plural(word.title) : word.title, after.map { plural($0.title) }]
        found.append(WordGroup(name: parts.compactMap(\.self).joined(separator: " "), files: own.map { left[$0.file].id }))
        let done = Set(own.map(\.file))
        left = left.enumerated().filter { !done.contains($0.offset) }.map(\.element)
    }
}

func has(_ name: String, wordsOf group: String) -> Bool {
    Set(words(group).map(\.key)).isSubset(of: words((name as NSString).deletingPathExtension).map(\.key))
}

private struct Word {
    let title: String
    let key: String       // the same for one and for many
}

private func words(_ text: String) -> [Word] {
    text.split { !$0.isLetter }.map(String.init).filter { $0.count > 2 || ($0.count == 2 && $0 == $0.uppercased()) }.map { word in
        // CV and HMRC stay as they are.
        let isShort = word.count < 6 && word == word.uppercased()
        let title = isShort || word.dropFirst().contains(where: \.isUppercase) && word != word.uppercased() ? word : word.prefix(1).uppercased() + word.dropFirst().lowercased()
        return Word(title: title, key: singular(word.lowercased()))
    }
}

private func plural(_ word: String) -> String {
    let low = word.lowercased()
    if low.hasSuffix("s"), !low.hasSuffix("ss"), !low.hasSuffix("us") { return word }
    if low.hasSuffix("y"), let last = low.dropLast().last, !"aeiou".contains(last) { return word.dropLast() + "ies" }
    return word + (["s", "x", "ch", "sh"].contains(where: low.hasSuffix) ? "es" : "s")
}
