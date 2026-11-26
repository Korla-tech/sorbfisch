import Foundation

// Run with:
// swiftc -parse-as-library sorbfisch/AudioBacklog.swift Tests/AudioBacklogChecks.swift -o /tmp/sorbfisch-backlog-checks
// /tmp/sorbfisch-backlog-checks
@main
struct AudioBacklogChecks {
    static func main() async throws {
        try await checkCapacityAndDrain()
        try await checkConcurrentDelivery()
        print("PASS: queued duration, capacity, overflow, drain, termination, empty chunks and concurrent delivery")
    }

    static func checkCapacityAndDrain() async throws {
        let backlog = AudioBacklog()
        let capacity = AudioBacklog.maximumChunkCount
        let (stream, continuation) = AsyncThrowingStream<[Float], Error>.makeStream(
            bufferingPolicy: .bufferingOldest(capacity)
        )
        precondition(backlog.snapshot.fractionFull == 0)
        for index in 0..<capacity {
            guard case .enqueued = backlog.yield(Array(repeating: Float(index), count: index + 1), to: continuation) else {
                preconditionFailure("Audio was dropped before capacity was reached")
            }
        }
        let sampleCount = capacity * (capacity + 1) / 2
        precondition(backlog.snapshot.sampleCount == sampleCount)
        precondition(backlog.snapshot.seconds == Double(sampleCount) / 16_000)
        precondition(backlog.snapshot.fractionFull == 1)

        guard case .dropped = backlog.yield([1, 2, 3], to: continuation) else {
            preconditionFailure("Expected overflow")
        }
        precondition(backlog.snapshot.sampleCount == sampleCount, "Dropped input must not count toward queued audio")
        precondition(backlog.snapshot.chunkCount == capacity)

        continuation.finish()
        var count = 0
        for try await samples in stream {
            precondition(samples == Array(repeating: Float(count), count: count + 1))
            backlog.dequeue(sampleCount: samples.count)
            count += 1
            precondition(backlog.snapshot.chunkCount == capacity - count)
        }
        precondition(count == capacity)
        precondition(backlog.snapshot.sampleCount == 0)
        precondition(backlog.snapshot.fractionFull == 0)
        guard case .terminated = backlog.yield([5, 6], to: continuation) else {
            preconditionFailure("Expected termination")
        }
        precondition(backlog.snapshot.chunkCount == 0)
        precondition(backlog.snapshot.sampleCount == 0)

        // A fresh recording starts with its own empty queue.
        precondition(AudioBacklog().snapshot.seconds == 0)
    }

    static func checkConcurrentDelivery() async throws {
        let backlog = AudioBacklog()
        let (stream, continuation) = AsyncThrowingStream<[Float], Error>.makeStream()
        let consumer = Task.detached {
            var total = 0
            for try await samples in stream {
                backlog.dequeue(sampleCount: samples.count)
                let snapshot = backlog.snapshot
                precondition(snapshot.sampleCount >= 0 && snapshot.chunkCount >= 0)
                total += 1
            }
            return total
        }
        let producer = Task.detached {
            for index in 0..<10_000 {
                // Empty chunks still occupy a stream slot but add no duration.
                let samples: [Float] = index.isMultiple(of: 2) ? [] : [1, 2, 3]
                guard case .enqueued = backlog.yield(samples, to: continuation) else {
                    preconditionFailure("Unbounded test stream must not drop audio")
                }
            }
            continuation.finish()
        }
        await producer.value
        let count = try await consumer.value
        precondition(count == 10_000)
        precondition(backlog.snapshot.chunkCount == 0 && backlog.snapshot.sampleCount == 0)
    }
}
