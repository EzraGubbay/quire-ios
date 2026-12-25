import FlyingSocks
import Foundation

/// A body that pauses between chunks. FlyingFox sends a body of unknown length chunked, one write per buffer.
struct PacedBytes: AsyncBufferedSequence {
    typealias Element = UInt8

    let data: Data
    let pacing: FixtureResponse.Pacing

    func makeAsyncIterator() -> Iterator {
        Iterator(remaining: data[...], pacing: pacing)
    }

    struct Iterator: AsyncBufferedIteratorProtocol {
        var remaining: Data
        let pacing: FixtureResponse.Pacing
        private var isFirst = true

        init(remaining: Data, pacing: FixtureResponse.Pacing) {
            self.remaining = remaining
            self.pacing = pacing
        }

        mutating func next() async throws -> UInt8? {
            try await nextBuffer(suggested: 1)?.first
        }

        mutating func nextBuffer(suggested count: Int) async throws -> [UInt8]? {
            guard !remaining.isEmpty else { return nil }
            if !isFirst { try await Task.sleep(for: pacing.interval) }
            isFirst = false
            let chunk = [UInt8](remaining.prefix(pacing.bytesPerChunk))
            remaining = remaining.dropFirst(chunk.count)
            return chunk
        }
    }
}
