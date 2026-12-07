import AppKit
import Foundation

/// I04D — Clipboard transaction for one editor paste.
///
/// Takes temporary ownership of a pasteboard, places dictation text, and can
/// put the snapshotted original contents back. Synchronization is best-effort
/// via `changeCount` only: external processes can race, so atomicity across
/// apps is not claimed. No keyboard, AX, event, or network access happens here.
@MainActor
@_spi(Testing)
public final class ClipboardTransfer {

    internal enum Error: Swift.Error, Sendable, Equatable {
        case busy              // a lease is already active
        case invalidText       // empty or more than 50,000 UTF-16 units
        case clipboardChanged  // contents changed while snapshotting
        case unavailable       // unreadable data or failed pasteboard write
        case tooLarge          // snapshot exceeds 64 items or 16 MiB
    }

    static let shared = ClipboardTransfer()

    private struct Lease {
        let id: UUID
        let originals: [NSPasteboardItem]
        var writtenCount: Int
        let privateDraft: Bool
        var hasWritten: Bool
        var pendingRestore = false
    }

    private static let ownershipType = NSPasteboard.PasteboardType("com.kenyu.voicepointer.clipboard-lease")
    private nonisolated static let maxItems = 64
    private nonisolated static let maxBytes = 16 * 1024 * 1024
    private static let maxTextUTF16Units = 50_000
    public nonisolated static let defaultSnapshotTimeoutNanoseconds: UInt64 = 150_000_000

    /// File-promise types can trigger synchronous cross-process file materialization, so speculative
    /// draft reservation at gesture start fails closed before reading them. Final delivery still tries
    /// fast-readable items under the bounded off-main-thread timeout.
    private nonisolated static let promiseTypeFragments = ["promised-file", "filepromise", "file-promise"]
    /// Speculative draft reservation at gesture start also fails closed on heavy uncompressed/media
    /// pasteboard types so starting dictation never forces lazy multi-hundred-MB image transcoding.
    private nonisolated static let heavyDraftTypes: Set<String> = [
        "public.tiff",
        "NeXT TIFF v4.0 pasteboard type",
        "com.adobe.pdf",
        "Apple PDF pasteboard type",
        "public.movie",
        "public.audio",
    ]

    private final class SnapshotCancellationBox: @unchecked Sendable {
        private let lock = NSLock()
        private var action: (@Sendable () -> Void)?
        private var cancelled = false
        func install(_ action: @escaping @Sendable () -> Void) {
            let runNow = lock.withLock { () -> Bool in
                if cancelled { return true }
                self.action = action
                return false
            }
            if runNow { action() }
        }
        func cancel() {
            let current = lock.withLock { () -> (@Sendable () -> Void)? in
                cancelled = true
                let previous = action
                action = nil
                return previous
            }
            current?()
        }
    }

    private final class SnapshotGate: @unchecked Sendable {
        private let lock = NSLock()
        private var inFlightCounts: [Int: Int] = [:]
        private var totalInFlight = 0
        private let maxTotalInFlight = 4

        func tryAcquire(changeCount: Int) -> Bool {
            lock.withLock {
                // Reject repeated reads against an already-wedged pasteboard generation,
                // while allowing a fresh user copy (new changeCount) to proceed up to the cap.
                guard inFlightCounts[changeCount, default: 0] == 0,
                      totalInFlight < maxTotalInFlight else { return false }
                inFlightCounts[changeCount] = 1
                totalInFlight += 1
                return true
            }
        }
        func release(changeCount: Int) {
            lock.withLock {
                if let count = inFlightCounts[changeCount], count > 1 {
                    inFlightCounts[changeCount] = count - 1
                } else {
                    inFlightCounts.removeValue(forKey: changeCount)
                }
                totalInFlight = max(0, totalInFlight - 1)
            }
        }
    }

    private final class OnceResume<Value: Sendable>: @unchecked Sendable {
        private let lock = NSLock()
        private var resumed = false
        private let continuation: CheckedContinuation<Value, Never>
        init(_ continuation: CheckedContinuation<Value, Never>) { self.continuation = continuation }
        func resume(returning value: Value) {
            let shouldResume = lock.withLock { () -> Bool in
                guard !resumed else { return false }
                resumed = true
                return true
            }
            if shouldResume { continuation.resume(returning: value) }
        }
    }

    private let pasteboard: NSPasteboard
    private let snapshotQueue = DispatchQueue(
        label: "com.kenyu.VoicePointer.clipboard-snapshot",
        qos: .userInitiated,
        attributes: .concurrent
    )
    private let snapshotGate = SnapshotGate()
    private var lease: Lease?
    private struct OwnChange { let before: Int; let after: Int }
    private var ownChanges: [OwnChange] = []

    /// Testing hook to inject a slow or failing background snapshot read without touching AppKit IPC.
    @_spi(Testing)
    public var snapshotReaderForTesting: (@Sendable (String, Int, Bool) -> Result<[[(String, Data)]], Swift.Error>)?
    /// Testing hook invoked after restoration items are rebuilt, immediately before the final abort check and write.
    @_spi(Testing)
    public var beforeFirstWriteCheckForTesting: (@MainActor () -> Void)?

    public init(pasteboard: NSPasteboard = .general) {
        self.pasteboard = pasteboard
    }

    /// Snapshot the current contents, replace them with `text`, and return the
    /// lease id used later with `restore(id:)` / `abandon(id:)`. All validation
    /// and snapshotting happen before the first write. A later write failure
    /// attempts restoration only while the board is still owned.
    func begin(text: String) throws -> UUID {
        try begin(text: Optional(text), expectedChangeCount: nil)
    }

    /// Non-blocking variant of `begin(text:)` that reads pasteboard items off the main thread
    /// with a bounded timeout so a lazy or wedged pasteboard provider cannot stall the UI.
    public func beginBounded(
        text: String,
        timeoutNanoseconds: UInt64 = defaultSnapshotTimeoutNanoseconds,
        cancellationToken: OperationCancellationToken? = nil,
        deadline: UInt64? = nil
    ) async throws -> UUID {
        try await beginAsync(
            text: Optional(text),
            expectedChangeCount: nil,
            timeoutNanoseconds: timeoutNanoseconds,
            cancellationToken: cancellationToken,
            deadline: deadline
        )
    }

    public var changeCount: Int { pasteboard.changeCount }

    /// Reserves the sentence's original snapshot without changing its clipboard contents.
    public func reserveDraft(expectedChangeCount: Int) throws -> UUID {
        if let inherited = try reusePendingDraft(expectedChangeCount: expectedChangeCount) {
            return inherited
        }
        return try begin(text: nil, expectedChangeCount: expectedChangeCount)
    }

    /// Non-blocking variant of `reserveDraft(expectedChangeCount:)` for live sessions.
    /// Reads pasteboard data off the main thread under a bounded timeout and fails closed on
    /// file-promise or heavy media types so callers degrade cleanly to `finalOnly`.
    public func reserveDraftBounded(
        expectedChangeCount: Int,
        timeoutNanoseconds: UInt64 = defaultSnapshotTimeoutNanoseconds,
        cancellationToken: OperationCancellationToken? = nil,
        deadline: UInt64? = nil
    ) async throws -> UUID {
        guard !Self.isAborted(cancellationToken: cancellationToken, deadline: deadline) else { throw Error.unavailable }
        if let inherited = try reusePendingDraft(expectedChangeCount: expectedChangeCount) {
            return inherited
        }
        return try await beginAsync(
            text: nil,
            expectedChangeCount: expectedChangeCount,
            timeoutNanoseconds: timeoutNanoseconds,
            cancellationToken: cancellationToken,
            deadline: deadline
        )
    }

    private func reusePendingDraft(expectedChangeCount: Int) throws -> UUID? {
        guard let active = lease, active.privateDraft, active.pendingRestore else { return nil }
        guard owns(id: active.id), acceptsCount(expectedChangeCount) else { throw Error.clipboardChanged }
        let id = UUID()
        let marker = inheritedMarker?.owner == active.id ? inheritedMarker!.marker : active.id
        // Rotate the owner token while keeping the first sentence's original snapshot.
        lease = Lease(id: id, originals: active.originals, writtenCount: active.writtenCount,
                      privateDraft: true, hasWritten: active.hasWritten)
        if active.hasWritten {
            // Ownership of the existing payload is still the predecessor's marker until our next write.
            inheritedMarker = (id, marker)
        }
        return id
    }
    private var inheritedMarker: (owner: UUID, marker: UUID)?

    private func acceptsCount(_ expected: Int) -> Bool {
        let current = pasteboard.changeCount
        if current == expected { return true }
        var count = expected
        for change in ownChanges where change.before == count { count = change.after }
        return count == current
    }
    private func noteOwnChange(from before: Int, to after: Int) {
        guard before != after else { return }
        ownChanges.append(.init(before: before, after: after))
        if ownChanges.count > 32 { ownChanges.removeFirst(ownChanges.count - 32) }
    }
    public func pendingDraftRestore(id: UUID) -> Bool { lease?.id == id && lease?.pendingRestore == true }

    /// One bounded actor turn allows a new sentence to inherit a still-owned original snapshot.
    /// A rotated token makes this delayed restoration incapable of touching its successor.
    public func releaseDraft(id: UUID) async -> Bool {
        guard var active = lease, active.id == id, active.privateDraft else { return false }
        active.pendingRestore = true; lease = active
        try? await Task.sleep(for: .milliseconds(10))
        return restore(id: id)
    }

    private func replacement(text: String, id: UUID, privateDraft: Bool) throws -> NSPasteboardItem {
        guard !text.isEmpty, text.utf16.count <= Self.maxTextUTF16Units else { throw Error.invalidText }
        let item = NSPasteboardItem()
        guard item.setString(text, forType: .string), item.setString(id.uuidString, forType: Self.ownershipType) else {
            throw Error.unavailable
        }
        if privateDraft {
            for name in ["org.nspasteboard.TransientType", "org.nspasteboard.ConcealedType"] {
                guard item.setData(Data(), forType: .init(name)) else { throw Error.unavailable }
            }
        }
        return item
    }

    private nonisolated static func isPromiseType(_ rawType: String) -> Bool {
        let lower = rawType.lowercased()
        return promiseTypeFragments.contains(where: { lower.contains($0) })
    }

    private nonisolated static func readSnapshot(
        from board: NSPasteboard,
        expectedChangeCount originalCount: Int,
        speculativeDraft: Bool
    ) -> Result<[[(String, Data)]], Swift.Error> {
        guard board.changeCount == originalCount else { return .failure(Error.clipboardChanged) }
        let items = board.pasteboardItems ?? []
        guard items.count <= maxItems else { return .failure(Error.tooLarge) }

        // Speculative draft reservation at gesture start fails closed on file-promise and heavy
        // uncompressed/media types before calling `data(forType:)`, which can trigger synchronous
        // cross-process file materialization or huge allocations. Final delivery (`speculativeDraft == false`)
        // still attempts fast-readable items within its off-main-thread timeout to avoid regressing ordinary pastes.
        if speculativeDraft {
            for item in items {
                for type in item.types {
                    if isPromiseType(type.rawValue) { return .failure(Error.unavailable) }
                    if heavyDraftTypes.contains(type.rawValue) { return .failure(Error.tooLarge) }
                }
            }
        }

        var snapshots: [[(String, Data)]] = []
        snapshots.reserveCapacity(items.count)
        var total = 0
        for item in items {
            var entries: [(String, Data)] = []
            for type in item.types {
                guard let raw = item.data(forType: type) else {
                    return .failure(Error.unavailable)
                }
                guard raw.count <= maxBytes - total else { return .failure(Error.tooLarge) }
                total += raw.count
                entries.append((type.rawValue, raw))
            }
            snapshots.append(entries)
        }
        guard board.changeCount == originalCount else { return .failure(Error.clipboardChanged) }
        return .success(snapshots)
    }

    private func begin(text: String?, expectedChangeCount: Int?) throws -> UUID {
        guard lease == nil else { throw Error.busy }
        if let text {
            guard !text.isEmpty, text.utf16.count <= Self.maxTextUTF16Units else { throw Error.invalidText }
        }

        let originalCount = pasteboard.changeCount
        guard expectedChangeCount == nil || acceptsCount(expectedChangeCount!) else { throw Error.clipboardChanged }
        let snapshots = try Self.readSnapshot(
            from: pasteboard,
            expectedChangeCount: originalCount,
            speculativeDraft: text == nil
        ).get()
        return try finalizeLease(text: text, originalCount: originalCount, snapshots: snapshots)
    }

    private nonisolated static func isAborted(
        cancellationToken: OperationCancellationToken?,
        deadline: UInt64?
    ) -> Bool {
        if Task.isCancelled || cancellationToken?.isCancelled == true { return true }
        if let deadline, DispatchTime.now().uptimeNanoseconds >= deadline { return true }
        return false
    }

    private func beginAsync(
        text: String?,
        expectedChangeCount: Int?,
        timeoutNanoseconds: UInt64,
        cancellationToken: OperationCancellationToken?,
        deadline: UInt64?
    ) async throws -> UUID {
        guard lease == nil else { throw Error.busy }
        if let text {
            guard !text.isEmpty, text.utf16.count <= Self.maxTextUTF16Units else { throw Error.invalidText }
        }

        guard !Self.isAborted(cancellationToken: cancellationToken, deadline: deadline) else { throw Error.unavailable }
        let effectiveTimeout: UInt64
        if let deadline {
            let now = DispatchTime.now().uptimeNanoseconds
            guard now < deadline else { throw Error.unavailable }
            effectiveTimeout = min(timeoutNanoseconds, deadline - now)
        } else {
            effectiveTimeout = timeoutNanoseconds
        }

        let originalCount = pasteboard.changeCount
        guard expectedChangeCount == nil || acceptsCount(expectedChangeCount!) else { throw Error.clipboardChanged }
        guard snapshotGate.tryAcquire(changeCount: originalCount) else { throw Error.unavailable }

        let boardName = pasteboard.name.rawValue
        let speculativeDraft = text == nil
        let queue = snapshotQueue
        let gate = snapshotGate
        let reader = snapshotReaderForTesting

        let result = await Self.readSnapshotBounded(
            boardName: boardName,
            originalCount: originalCount,
            speculativeDraft: speculativeDraft,
            timeoutNanoseconds: effectiveTimeout,
            queue: queue,
            gate: gate,
            reader: reader
        )

        guard !Self.isAborted(cancellationToken: cancellationToken, deadline: deadline) else { throw Error.unavailable }
        let snapshots = try result.get()
        return try finalizeLease(
            text: text,
            originalCount: originalCount,
            snapshots: snapshots,
            cancellationToken: cancellationToken,
            deadline: deadline
        )
    }

    /// Runs off the main actor so neither the background pasteboard read nor the timeout/cancellation
    /// handlers inherit `@MainActor` isolation.
    private nonisolated static func readSnapshotBounded(
        boardName: String,
        originalCount: Int,
        speculativeDraft: Bool,
        timeoutNanoseconds: UInt64,
        queue: DispatchQueue,
        gate: SnapshotGate,
        reader: (@Sendable (String, Int, Bool) -> Result<[[(String, Data)]], Swift.Error>)?
    ) async -> Result<[[(String, Data)]], Swift.Error> {
        let cancelBox = SnapshotCancellationBox()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                let once = OnceResume(continuation)
                let clampedTimeout = Int(min(timeoutNanoseconds, UInt64(Int.max)))
                let timer = DispatchSource.makeTimerSource(queue: DispatchQueue.global(qos: .userInitiated))
                timer.schedule(deadline: .now() + .nanoseconds(clampedTimeout))
                timer.setEventHandler {
                    timer.cancel()
                    once.resume(returning: .failure(Error.unavailable))
                }
                timer.resume()
                cancelBox.install {
                    timer.cancel()
                    once.resume(returning: .failure(Error.unavailable))
                }

                queue.async {
                    defer {
                        gate.release(changeCount: originalCount)
                        timer.cancel()
                    }
                    let snapshot: Result<[[(String, Data)]], Swift.Error>
                    if let reader {
                        snapshot = reader(boardName, originalCount, speculativeDraft)
                    } else {
                        let board = NSPasteboard(name: NSPasteboard.Name(boardName))
                        snapshot = Self.readSnapshot(
                            from: board,
                            expectedChangeCount: originalCount,
                            speculativeDraft: speculativeDraft
                        )
                    }
                    once.resume(returning: snapshot)
                }
            }
        } onCancel: {
            cancelBox.cancel()
        }
    }

    private func finalizeLease(
        text: String?,
        originalCount: Int,
        snapshots: [[(String, Data)]],
        cancellationToken: OperationCancellationToken? = nil,
        deadline: UInt64? = nil
    ) throws -> UUID {
        guard lease == nil else { throw Error.busy }
        guard !Self.isAborted(cancellationToken: cancellationToken, deadline: deadline) else { throw Error.unavailable }
        // Someone else touched the pasteboard while we were reading: no mutation.
        guard pasteboard.changeCount == originalCount else { throw Error.clipboardChanged }

        // Preconstruct the replacement item and the restoration items.
        let id = UUID()
        let textItem = try text.map { try replacement(text: $0, id: id, privateDraft: false) }
        var originals: [NSPasteboardItem] = []
        originals.reserveCapacity(snapshots.count)
        for entries in snapshots {
            guard !Self.isAborted(cancellationToken: cancellationToken, deadline: deadline) else { throw Error.unavailable }
            let restored = NSPasteboardItem()
            for (rawType, data) in entries {
                guard !Self.isAborted(cancellationToken: cancellationToken, deadline: deadline) else { throw Error.unavailable }
                guard restored.setData(data, forType: NSPasteboard.PasteboardType(rawType)) else { throw Error.unavailable }
            }
            originals.append(restored)
        }

        beforeFirstWriteCheckForTesting?()
        // Recheck cancellation and deadline immediately before the first pasteboard mutation so
        // rebuilding large restoration items can never push a write past expiry.
        guard !Self.isAborted(cancellationToken: cancellationToken, deadline: deadline) else { throw Error.unavailable }
        guard pasteboard.changeCount == originalCount else { throw Error.clipboardChanged }
        guard let textItem else {
            lease = Lease(id: id, originals: originals, writtenCount: originalCount, privateDraft: true, hasWritten: false)
            return id
        }
        _ = try writeReplacement(textItem, id: id, originals: originals, before: originalCount, currentHostOnly: false)
        lease = Lease(id: id, originals: originals, writtenCount: pasteboard.changeCount, privateDraft: false, hasWritten: true)
        return id
    }

    public func owns(id: UUID) -> Bool {
        guard let active = lease, active.id == id else { return false }
        return pasteboard.changeCount == active.writtenCount &&
            (!active.hasWritten || pasteboard.string(forType: Self.ownershipType) ==
             (inheritedMarker?.owner == id ? inheritedMarker!.marker.uuidString : id.uuidString))
    }

    /// Reuses the original snapshot. A user copy invalidates ownership; it is never snapshotted again.
    public func updateDraft(text: String, id: UUID) throws {
        guard var active = lease, active.id == id, active.privateDraft, !active.pendingRestore else { throw Error.clipboardChanged }
        let item = try replacement(text: text, id: id, privateDraft: true)
        guard owns(id: id) else { lease = nil; throw Error.clipboardChanged }
        active.writtenCount = try writeReplacement(item, id: id, originals: active.originals,
            before: active.writtenCount, currentHostOnly: true)
        active.hasWritten = true
        inheritedMarker = nil
        lease = active
    }

    /// Same write/owner checks for both routes; callers retain their distinct admission and lease setup.
    private func writeReplacement(_ item: NSPasteboardItem, id: UUID, originals: [NSPasteboardItem],
                                  before: Int, currentHostOnly: Bool) throws -> Int {
        let cleared = currentHostOnly ? pasteboard.prepareForNewContents(with: .currentHostOnly) : pasteboard.clearContents()
        noteOwnChange(from: before, to: cleared)
        guard pasteboard.changeCount == cleared else { lease = nil; throw Error.clipboardChanged }
        guard pasteboard.writeObjects([item]) else {
            lease = nil
            if pasteboard.changeCount == cleared { _ = rewrite(originals) }
            throw Error.unavailable
        }
        guard pasteboard.string(forType: Self.ownershipType) == id.uuidString else {
            lease = nil; throw Error.clipboardChanged
        }
        let written = pasteboard.changeCount
        noteOwnChange(from: cleared, to: written)
        return written
    }

    /// Restore the snapshotted original contents. Returns false for an unknown
    /// lease id or when the pasteboard changed after our write (a later user
    /// copy is never clobbered). Ownership is released regardless of outcome.
    public func restore(id: UUID) -> Bool {
        guard let active = lease, active.id == id else { return false }
        let owned = owns(id: id)
        lease = nil; inheritedMarker = nil
        guard pasteboard.changeCount == active.writtenCount else { return false }
        if !active.hasWritten { return true }
        guard owned else { return false }
        return rewrite(active.originals)
    }

    /// Drop the lease without writing the pasteboard: a delayed paste may
    /// still need to read the dictation text. Unknown id: no mutation.
    public func abandon(id: UUID) {
        if lease?.id == id { lease = nil; inheritedMarker = nil }
    }

    /// Clear, then write `items`; an empty snapshot restores an empty board.
    private func rewrite(_ items: [NSPasteboardItem]) -> Bool {
        let before = pasteboard.changeCount
        let cleared = pasteboard.clearContents()
        noteOwnChange(from: before, to: cleared)
        guard pasteboard.changeCount == cleared else { return false }
        let result = items.isEmpty ? true : pasteboard.writeObjects(items)
        if result { noteOwnChange(from: cleared, to: pasteboard.changeCount) }
        return result
    }
}
