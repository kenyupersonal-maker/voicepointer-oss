import AppKit
import Foundation
@_spi(Testing) import VoicePointerCore

/// L1's single integration check. Uses a disposable named pasteboard and an in-memory editor;
/// the real draft pump, changed-range transaction, and clipboard lease run without AX or key events.
@MainActor
enum InlineDraftClipboardChecks {
    @MainActor
    private final class Editor: InlineTranscriptDelivering, Sendable {
        let transfer: ClipboardTransfer
        let lease: UUID
        var draft: InlineDraftTransaction
        var document = "prefix|suffix"
        var selection = NSRange(location: 7, length: 0)
        var sequences: [UInt64] = []
        var times: [TimeInterval] = []
        var plans: [InlineDraftTransaction.Plan] = []
        var clipboardLost = false

        init(transfer: ClipboardTransfer, lease: UUID) {
            self.transfer = transfer
            self.lease = lease
            draft = InlineDraftTransaction(originalText: document, selection: selection)!
        }

        func updateDraft(text: String, sequence: UInt64, session: ComposerActionSession?) async -> InlineDraftUpdateOutcome {
            sequences.append(sequence)
            times.append(ProcessInfo.processInfo.systemUptime)
            guard !clipboardLost, transfer.owns(id: lease) else { clipboardLost = true; return .unsupported }
            switch draft.prepare(text: text, sequence: sequence, currentDocument: document,
                                 currentSelection: selection, replacingOnlyChanges: true) {
            case .unchanged, .stale: return .unchanged
            case .replace(let plan):
                do {
                    if !plan.text.isEmpty { try transfer.updateDraft(text: plan.text, id: lease) }
                } catch { clipboardLost = true; return .unsupported }
                plans.append(plan)
                document = (document as NSString).replacingCharacters(in: plan.replaceRange, with: plan.text)
                selection = plan.expectedSelection
                return draft.confirm(planID: plan.id, observedDocument: document, observedSelection: selection) ? .updated : .unconfirmed
            case .abandoned, .busy: return .abandoned
            }
        }

        func deliver(text: String, action: VoiceReleaseAction, session: ComposerActionSession?) async -> ComposerActionOutcome {
            guard !clipboardLost, transfer.owns(id: lease) else {
                transfer.abandon(id: lease)
                return .deliveryFailed
            }
            let outcome = await updateDraft(text: text, sequence: UInt64.max, session: session)
            guard outcome == .updated || outcome == .unchanged else { transfer.abandon(id: lease); return .deliveryUnconfirmed }
            return transfer.restore(id: lease) ? .kept : .deliveryFailed
        }
    }

    private static func waitUntil(_ condition: @MainActor () -> Bool) async -> Bool {
        let end = ProcessInfo.processInfo.systemUptime + 2
        while !condition() {
            if ProcessInfo.processInfo.systemUptime >= end { return false }
            try? await Task.sleep(for: .milliseconds(2))
        }
        return true
    }

    static func run() async -> [String] {
        var failures: [String] = []
        func expect(_ value: Bool, _ label: String) { if !value { failures.append("L1 " + label) } }
        let board = NSPasteboard(name: .init("VoicePointerL1Fixture." + UUID().uuidString))
        defer { board.releaseGlobally() }
        let transfer = ClipboardTransfer(pasteboard: board)
        func copy(_ text: String) {
            _ = board.clearContents()
            expect(board.setString(text, forType: .string), "fixture clipboard write")
        }
        func event(_ seq: UInt64, _ text: String, _ speech: UUID) -> SpeechInputEvent {
            .init(sessionID: speech, sequence: seq, observedMilliseconds: 0, kind: .partial, text: text)
        }
        do {
            copy("original synthetic clipboard")
            let start = board.changeCount
            let lease = try transfer.reserveDraft(expectedChangeCount: start)
            expect(board.changeCount == start && board.string(forType: .string) == "original synthetic clipboard",
                   "sentence-start borrow does not write")
            do { _ = try transfer.reserveDraft(expectedChangeCount: start); failures.append("L1 sentence borrowed twice") }
            catch { /* The same sentence keeps its first snapshot. */ }
            let editor = Editor(transfer: transfer, lease: lease)
            let speech = UUID()
            let token = ComposerActionSession(testIdentifier: 1)
            let pump = InlineDraftPump(deliverer: editor, session: token, speechSessionID: speech)
            pump.enqueue(event(1, "red fox tail", speech))
            guard await waitUntil({ !pump.isUpdating && editor.plans.count == 1 }) else { return failures + ["L1 first draft timeout"] }
            for seq in 2...10 { pump.enqueue(event(UInt64(seq), seq == 10 ? "blue fox tail" : "intermediate", speech)) }
            guard await waitUntil({ !pump.isUpdating }) else { return failures + ["L1 merged draft timeout"] }
            expect(editor.sequences == [1, 10], "coalesces latest draft")
            expect(editor.times.count == 2 && editor.times[1] - editor.times[0] >= 0.250, "at least 250ms between drafts")
            expect(editor.plans.last?.replaceRange == NSRange(location: 7, length: 3) && editor.plans.last?.text == "blue",
                   "only changed segment replaces common prefix and suffix")
            expect(editor.draft.writtenRange == NSRange(location: 7, length: 13) && editor.selection.location == 20,
                   "changed segment retains entire draft ownership and end caret")
            let ownedCount = board.changeCount
            pump.enqueue(event(11, "blue fox tail", speech))
            guard await waitUntil({ !pump.isUpdating }) else { return failures + ["L1 identical draft timeout"] }
            expect(editor.sequences == [1, 10] && board.changeCount == ownedCount, "identical draft does not write")
            let types = board.pasteboardItems?.first?.types ?? []
            expect(types.contains(.init("org.nspasteboard.TransientType")) && types.contains(.init("org.nspasteboard.ConcealedType")),
                   "private clipboard markers")
            await pump.finish()
            let final = await editor.deliver(text: "blue fox tail!", action: .stop, session: token)
            expect(final == .kept && board.string(forType: .string) == "original synthetic clipboard" && !transfer.owns(id: lease),
                   "one sentence restores original after final")

            // A copy after sentence-start reservation but before its first draft is also external.
            let beforeFirst = try transfer.reserveDraft(expectedChangeCount: board.changeCount)
            copy("user copy before first draft")
            let copiedBefore = board.changeCount
            do { try transfer.updateDraft(text: "must not paste", id: beforeFirst); failures.append("L1 copied start accepted") }
            catch { }
            expect(!transfer.restore(id: beforeFirst) && board.changeCount == copiedBefore &&
                   board.string(forType: .string) == "user copy before first draft", "pre-draft copy survives without restore")

            let nextLease = try transfer.reserveDraft(expectedChangeCount: board.changeCount)
            let nextEditor = Editor(transfer: transfer, lease: nextLease)
            let nextSpeech = UUID()
            let nextToken = ComposerActionSession(testIdentifier: 2)
            let nextPump = InlineDraftPump(deliverer: nextEditor, session: nextToken, speechSessionID: nextSpeech)
            nextPump.enqueue(event(1, "confirmed draft", nextSpeech))
            guard await waitUntil({ !nextPump.isUpdating && nextEditor.plans.count == 1 }) else { return failures + ["L1 next draft timeout"] }
            copy("user copy midway")
            let copiedCount = board.changeCount
            nextPump.enqueue(event(2, "new draft", nextSpeech))
            guard await waitUntil({ !nextPump.isUpdating }) else { return failures + ["L1 copy detection timeout"] }
            nextPump.enqueue(event(3, "must stay final-only", nextSpeech))
            await nextPump.finish()
            let failedFinal = await nextEditor.deliver(text: "must not overwrite user copy", action: .stop, session: nextToken)
            expect(nextEditor.sequences == [1, 2] && nextEditor.draft.lastDraft == "confirmed draft" && failedFinal == .deliveryFailed,
                   "copy switches remaining drafts to final-only and visible failure")
            expect(board.changeCount == copiedCount && board.string(forType: .string) == "user copy midway" &&
                   !transfer.restore(id: nextLease), "midway copy survives without restoration or another borrow")
        } catch { failures.append("L1 fixture lease unavailable") }

        // Bounded off-main-thread snapshot: preserves normal contents, rejects promise/heavy types before read,
        // and times out without wedging the main thread or piling up concurrent snapshot work.
        do {
            copy("bounded original")
            let lease = try await transfer.reserveDraftBounded(expectedChangeCount: board.changeCount)
            try transfer.updateDraft(text: "draft write", id: lease)
            expect(transfer.restore(id: lease) && board.string(forType: .string) == "bounded original",
                   "bounded reserveDraft restores normal text")

            let beginLease = try await transfer.beginBounded(text: "final paste")
            expect(board.string(forType: .string) == "final paste", "bounded begin writes text")
            expect(transfer.restore(id: beginLease) && board.string(forType: .string) == "bounded original",
                   "bounded begin restores normal text")

            // File-promise pasteboard types fail closed on speculative draft reservation,
            // while fast-readable promise items still succeed and restore on final `beginBounded`.
            let promiseItem = NSPasteboardItem()
            _ = promiseItem.setString("kept text", forType: .string)
            _ = promiseItem.setData(Data([1, 2, 3]), forType: .init("com.apple.pasteboard.promised-file-content-type"))
            _ = board.clearContents()
            _ = board.writeObjects([promiseItem])
            let promiseCount = board.changeCount
            do {
                _ = try await transfer.reserveDraftBounded(expectedChangeCount: promiseCount)
                failures.append("L1 promise type must be rejected on speculative draft")
            } catch {
                expect(board.changeCount == promiseCount, "rejected promise type leaves board untouched")
            }
            let promiseFinalLease = try await transfer.beginBounded(text: "final over fast promise")
            expect(board.string(forType: .string) == "final over fast promise", "final bounded paste works over fast promise")
            expect(transfer.restore(id: promiseFinalLease) && board.string(forType: .string) == "kept text",
                   "final bounded paste restores fast promise board")

            // Heavy uncompressed TIFF fails closed on speculative draft reservation, leaving board untouched.
            let tiffItem = NSPasteboardItem()
            _ = tiffItem.setData(Data([0x49, 0x49, 0x2A, 0x00]), forType: .tiff)
            _ = board.clearContents()
            _ = board.writeObjects([tiffItem])
            let tiffCount = board.changeCount
            do {
                _ = try await transfer.reserveDraftBounded(expectedChangeCount: tiffCount)
                failures.append("L1 heavy tiff type must fail closed on speculative draft")
            } catch {
                expect(board.changeCount == tiffCount, "rejected tiff type leaves board untouched")
            }

            // Two slow background snapshots wedged simultaneously still reject duplicate reads on each
            // wedged generation, yet allow a 3rd fresh plain-text user copy to succeed immediately.
            copy("slow provider fixture 1")
            let wedgedCount1 = board.changeCount
            let gate1 = DispatchSemaphore(value: 0)
            let reader1Finished = OperationCancellationToken()
            let gate2 = DispatchSemaphore(value: 0)
            let reader2Finished = OperationCancellationToken()
            transfer.snapshotReaderForTesting = { _, expectedCount, _ in
                if expectedCount == wedgedCount1 {
                    _ = gate1.wait(timeout: .now() + .seconds(2))
                    reader1Finished.cancel()
                    return .success([[("public.utf8-plain-text", Data("slow provider fixture 1".utf8))]])
                }
                return .success([[("public.utf8-plain-text", Data("fresh user copy".utf8))]])
            }
            let started = ProcessInfo.processInfo.systemUptime
            do {
                _ = try await transfer.reserveDraftBounded(expectedChangeCount: wedgedCount1, timeoutNanoseconds: 40_000_000)
                failures.append("L1 slow reader 1 must time out")
            } catch {
                let elapsed = ProcessInfo.processInfo.systemUptime - started
                expect(elapsed < 0.35, "timeout returns promptly without hanging main thread")
            }
            let secondStarted = ProcessInfo.processInfo.systemUptime
            do {
                _ = try await transfer.reserveDraftBounded(expectedChangeCount: wedgedCount1, timeoutNanoseconds: 200_000_000)
                failures.append("L1 overlapping snapshot on same wedged generation must fail fast")
            } catch {
                let elapsed = ProcessInfo.processInfo.systemUptime - secondStarted
                expect(elapsed < 0.05, "overlapping snapshot on same wedged generation fails fast")
            }
            // Wedge a second distinct pasteboard generation as well.
            copy("slow provider fixture 2")
            let wedgedCount2 = board.changeCount
            transfer.snapshotReaderForTesting = { _, expectedCount, _ in
                if expectedCount == wedgedCount2 {
                    _ = gate2.wait(timeout: .now() + .seconds(2))
                    reader2Finished.cancel()
                    return .success([[("public.utf8-plain-text", Data("slow provider fixture 2".utf8))]])
                }
                return .success([[("public.utf8-plain-text", Data("fresh user copy".utf8))]])
            }
            do {
                _ = try await transfer.reserveDraftBounded(expectedChangeCount: wedgedCount2, timeoutNanoseconds: 40_000_000)
                failures.append("L1 slow reader 2 must time out")
            } catch {}
            // User copies fresh plain text while two old generations are still wedged: final paste succeeds immediately.
            copy("fresh user copy")
            let freshLease = try await transfer.beginBounded(text: "delivered over fresh copy")
            expect(board.string(forType: .string) == "delivered over fresh copy",
                   "fresh user copy succeeds while two old wedged reads are still in flight")
            expect(transfer.restore(id: freshLease) && board.string(forType: .string) == "fresh user copy",
                   "fresh user copy restores cleanly")

            gate1.signal()
            gate2.signal()
            expect(await waitUntil({ reader1Finished.isCancelled && reader2Finished.isCancelled }),
                   "slow readers release once unblocked")
            try? await Task.sleep(for: .milliseconds(20))

            // Session cancellation during background snapshot never mutates the clipboard.
            copy("cancel guard clipboard")
            let cancelCount = board.changeCount
            let sessionCancel = OperationCancellationToken()
            transfer.snapshotReaderForTesting = { _, _, _ in
                sessionCancel.cancel()
                return .success([[("public.utf8-plain-text", Data("cancel guard clipboard".utf8))]])
            }
            do {
                _ = try await transfer.beginBounded(text: "must not write", cancellationToken: sessionCancel)
                failures.append("L1 cancelled session must not write clipboard")
            } catch {
                expect(board.changeCount == cancelCount && board.string(forType: .string) == "cancel guard clipboard",
                       "cancelled session leaves clipboard completely unmutated")
            }
            // Deadline expiring AFTER snapshot read (during restoration item rebuild, right before first write)
            // must still abort without mutating the clipboard.
            transfer.snapshotReaderForTesting = { _, _, _ in
                .success([[("public.utf8-plain-text", Data("cancel guard clipboard".utf8))]])
            }
            transfer.beforeFirstWriteCheckForTesting = {
                Thread.sleep(forTimeInterval: 0.025)
            }
            let tightDeadline = DispatchTime.now().uptimeNanoseconds + 10_000_000
            do {
                _ = try await transfer.beginBounded(text: "must not write past rebuild deadline", deadline: tightDeadline)
                failures.append("L1 deadline crossed during snapshot rebuild must not write clipboard")
            } catch {
                expect(board.changeCount == cancelCount && board.string(forType: .string) == "cancel guard clipboard",
                       "deadline crossed during snapshot rebuild leaves clipboard completely unmutated")
            }
            // Cancellation arriving AFTER snapshot read (right before first write) also leaves clipboard unmutated.
            let lateCancel = OperationCancellationToken()
            transfer.beforeFirstWriteCheckForTesting = {
                lateCancel.cancel()
            }
            do {
                _ = try await transfer.beginBounded(text: "must not write on late cancel", cancellationToken: lateCancel)
                failures.append("L1 late cancellation before first write must not write clipboard")
            } catch {
                expect(board.changeCount == cancelCount && board.string(forType: .string) == "cancel guard clipboard",
                       "late cancellation before first write leaves clipboard completely unmutated")
            }
            transfer.beforeFirstWriteCheckForTesting = nil
            // Expired deadline also refuses before any clipboard write.
            transfer.snapshotReaderForTesting = nil
            do {
                _ = try await transfer.beginBounded(text: "must not write expired", deadline: DispatchTime.now().uptimeNanoseconds)
                failures.append("L1 expired deadline must not write clipboard")
            } catch {
                expect(board.changeCount == cancelCount && board.string(forType: .string) == "cancel guard clipboard",
                       "expired deadline leaves clipboard completely unmutated")
            }

            let recovered = try await transfer.reserveDraftBounded(expectedChangeCount: board.changeCount)
            expect(transfer.restore(id: recovered), "recovers once wedged snapshot finishes")
        } catch {
            transfer.snapshotReaderForTesting = nil
            transfer.beforeFirstWriteCheckForTesting = nil
            failures.append("L1 bounded snapshot checks failed unexpectedly")
        }
        return failures
    }
}
