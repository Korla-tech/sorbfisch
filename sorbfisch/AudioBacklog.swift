import Foundation

nonisolated final class AudioBacklog: @unchecked Sendable {
    static let maximumChunkCount = 320

    nonisolated struct Snapshot: Sendable {
        let sampleCount: Int
        let chunkCount: Int

        var seconds: Double { Double(sampleCount) / 16_000 }
        var fractionFull: Double {
            min(Double(chunkCount) / Double(AudioBacklog.maximumChunkCount), 1)
        }
    }

    private let lock = NSLock()
    private var sampleCount = 0
    private var chunkCount = 0

    func yield(_ samples: [Float], to continuation: AsyncThrowingStream<[Float], Error>.Continuation) -> AsyncThrowingStream<[Float], Error>.Continuation.YieldResult {
        // A waiting consumer can take these samples before yield returns.
        enqueue(sampleCount: samples.count)
        let result = continuation.yield(samples)
        switch result {
        case .enqueued:
            break
        case .dropped(let dropped):
            dequeue(sampleCount: dropped.count)
        case .terminated:
            dequeue(sampleCount: samples.count)
        @unknown default:
            dequeue(sampleCount: samples.count)
        }
        return result
    }

    private func enqueue(sampleCount: Int) {
        lock.lock()
        defer { lock.unlock() }
        self.sampleCount += sampleCount
        chunkCount += 1
    }

    func dequeue(sampleCount: Int) {
        lock.lock()
        defer { lock.unlock() }
        self.sampleCount -= sampleCount
        chunkCount -= 1
    }

    var snapshot: Snapshot {
        lock.lock()
        defer { lock.unlock() }
        return Snapshot(sampleCount: sampleCount, chunkCount: chunkCount)
    }
}

nonisolated struct MicrophoneMeter: Sendable {
    let level: Float
    let queuedAudio: AudioBacklog.Snapshot
}
