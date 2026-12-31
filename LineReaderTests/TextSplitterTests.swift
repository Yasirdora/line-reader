import Testing
@testable import LineReader

struct TextSplitterTests {
    @Test func splitsAtSentences() {
        let pieces = TextSplitter.pieces(of: "Shh. Don't move.\n\nDid you hear that?")
        #expect(pieces.map(\.text) == ["Shh.", "Don't move.", "Did you hear that?"])
        #expect(pieces.allSatisfy { $0.endsSentence })
    }

    @Test func splitsALongSentenceAndPausesOnlyAtItsEnd() {
        let clause = "this part of the sentence goes on for quite a while,"
        let pieces = TextSplitter.pieces(of: Array(repeating: clause, count: 12).joined(separator: " ") + " and ends.")
        #expect(pieces.count > 1)
        #expect(pieces.allSatisfy { $0.text.count <= TextSplitter.longestPiece })
        #expect(pieces.dropLast().allSatisfy { !$0.endsSentence })
        #expect(pieces.last?.endsSentence == true)
    }

    @Test func losesNoLetters() {
        let text = String(repeating: "word ", count: 200) + String(repeating: "x", count: 500)
        let joined = TextSplitter.pieces(of: text).map(\.text).joined()
        #expect(joined.filter { !$0.isWhitespace } == text.filter { !$0.isWhitespace })
    }

    @Test func dropsPiecesThatMakeNoSound() {
        #expect(TextSplitter.pieces(of: "  … — \n ...").isEmpty)
        #expect(TextSplitter.pieces(of: "").isEmpty)
    }
}
