// Turns a file into something the model can read: some text, or a small image.

import AppKit
import ImageIO
import PDFKit
import UniformTypeIdentifiers

enum Content: @unchecked Sendable {
    case text(String)
    case image(CGImage)
    case nothing
}

// The model holds 8,192 tokens, and the start of a document says what it is.
private let textLimit = 3000
private let documentSizeLimit = 50_000_000

func readContent(of url: URL) -> Content {
    let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
    let ext = url.pathExtension.lowercased()
    let type = UTType(filenameExtension: ext)

    if type?.conforms(to: .image) == true, let image = readImage(url) { return .image(image) }
    switch ext {
    case "pdf":
        return size <= documentSizeLimit ? readPDF(url) : .nothing
    case "docx", "doc", "rtf", "odt":
        return size <= documentSizeLimit ? readDocument(url, ext) : .nothing
    case "html", "htm":
        return text(readStart(of: url).map(stripTags))
    default:
        return text(readStart(of: url))
    }
}

// What macOS and the file itself say about where it came from. Only the site's
// name is kept of a download address, because the rest can hold private codes.
func readFacts(of url: URL) -> String {
    var facts: [String] = []
    if attribute("kMDItemIsScreenCapture", of: url) as? Bool == true { facts.append("a screenshot") }
    let sources = attribute("kMDItemWhereFroms", of: url) as? [String] ?? []
    if let site = sources.lazy.compactMap({ URL(string: $0)?.host() }).first { facts.append("downloaded from \(site)") }
    let type = UTType(filenameExtension: url.pathExtension.lowercased())
    if type?.conforms(to: .image) == true, let source = CGImageSourceCreateWithURL(url as CFURL, nil),
       let details = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
       let camera = (details[kCGImagePropertyTIFFDictionary] as? [CFString: Any])?[kCGImagePropertyTIFFModel] as? String {
        facts.append("taken with a camera, \(camera.prefix(40))")
    }
    return facts.joined(separator: "; ")
}

private func attribute(_ name: String, of url: URL) -> Any? {
    let key = "com.apple.metadata:\(name)"
    let size = getxattr(url.path, key, nil, 0, 0, 0)
    guard size > 0, size < 65_536 else { return nil }
    var data = Data(count: size)
    let count = data.withUnsafeMutableBytes { getxattr(url.path, key, $0.baseAddress, size, 0, 0) }
    guard count == size else { return nil }
    return try? PropertyListSerialization.propertyList(from: data, format: nil)
}

private func text(_ raw: String?) -> Content {
    let words = (raw ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
    return words.count < 10 ? .nothing : .text(String(words.prefix(textLimit)))
}

private func readImage(_ url: URL) -> CGImage? {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
    return CGImageSourceCreateThumbnailAtIndex(source, 0, [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: 1024,
    ] as CFDictionary)
}

private func readPDF(_ url: URL) -> Content {
    guard let pdf = PDFDocument(url: url), !pdf.isLocked, let first = pdf.page(at: 0) else { return .nothing }
    let pages = (0..<min(3, pdf.pageCount)).compactMap { pdf.page(at: $0)?.string }
    if case .text(let words) = text(pages.joined(separator: "\n")) { return .text(words) }
    // A scan has no text, so show the model the first page.
    let page = first.thumbnail(of: NSSize(width: 1024, height: 1024), for: .cropBox)
    return page.cgImage(forProposedRect: nil, context: nil, hints: nil).map(Content.image) ?? .nothing
}

private func readDocument(_ url: URL, _ ext: String) -> Content {
    let types: [String: NSAttributedString.DocumentType] = [
        "docx": .officeOpenXML, "doc": .docFormat, "rtf": .rtf, "odt": .openDocument,
    ]
    guard let type = types[ext] else { return .nothing }
    return text((try? NSAttributedString(url: url, options: [.documentType: type], documentAttributes: nil))?.string)
}

// The first 64 KB of a text file, or nil for a binary file.
private func readStart(of url: URL) -> String? {
    guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
    defer { try? handle.close() }
    guard let data = try? handle.read(upToCount: 65_536), !data.contains(0) else { return nil }
    let string = String(decoding: data, as: UTF8.self)
    let broken = string.unicodeScalars.lazy.filter { $0 == "\u{FFFD}" }.count
    return broken * 20 > string.count ? nil : string
}

// AppKit can read HTML too, but it may fetch remote images. Stow stays offline.
func stripTags(_ html: String) -> String {
    html.replacingOccurrences(of: "(?is)<(script|style|svg)\\b.*?</\\1>", with: " ", options: .regularExpression)
        .replacingOccurrences(of: "(?s)<[^>]*>", with: " ", options: .regularExpression)
}
