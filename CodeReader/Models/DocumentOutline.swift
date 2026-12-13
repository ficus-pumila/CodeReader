import Foundation

struct DocumentOutline: Codable, Sendable {
    let chapters: [OutlineChapter]
}

struct OutlineChapter: Codable, Sendable {
    let title: String
    let goal: String
    let sourceFiles: [String]
}
