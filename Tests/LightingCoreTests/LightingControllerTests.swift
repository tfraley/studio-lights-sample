import XCTest
@testable import LightingCore

@MainActor
private final class ControlledBackend: LightingBackend {
    enum Failure: Error { case simulated }
    let sample = LightingPreset(id: "demo", name: "Demo")
    var failRefresh = false
    var failApply = false
    var holdApply = false
    var applyCount = 0
    private var startedWaiter: CheckedContinuation<Void, Never>?
    private var releaseWaiter: CheckedContinuation<Void, Never>?

    func presets() async throws -> [LightingPreset] {
        if failRefresh { throw Failure.simulated }
        return [sample]
    }

    func apply(_ preset: LightingPreset) async throws {
        applyCount += 1
        if holdApply {
            await withCheckedContinuation { continuation in
                releaseWaiter = continuation
                startedWaiter?.resume()
                startedWaiter = nil
            }
        }
        try Task.checkCancellation()
        if failApply { throw Failure.simulated }
    }

    func waitUntilStarted() async {
        if releaseWaiter != nil { return }
        await withCheckedContinuation { startedWaiter = $0 }
    }

    func release() {
        releaseWaiter?.resume()
        releaseWaiter = nil
    }
}

@MainActor
final class LightingControllerTests: XCTestCase {
    func testCompleteSimulatedSequence() async throws {
        let backend = DemoLightingBackend()
        let controller = LightingController(backend: backend)
        try await controller.refresh()
        try await controller.apply(presetID: "demo-record")
        try await controller.apply(presetID: "demo-off")
        XCTAssertEqual(backend.appliedPresetIDs, ["demo-record", "demo-off"])
        XCTAssertEqual(controller.status, .complete)
        XCTAssertFalse(controller.isRunning)
    }

    func testUnknownPresetNeverReachesBackend() async throws {
        let backend = ControlledBackend()
        let controller = LightingController(backend: backend)
        try await controller.refresh()
        do {
            try await controller.apply(presetID: "not-a-preset")
            XCTFail("Expected unknown preset")
        } catch {
            XCTAssertEqual(error as? LightingError, .unknownPreset)
        }
        XCTAssertEqual(backend.applyCount, 0)
        XCTAssertFalse(controller.isRunning)
    }

    func testFailureReleasesOwnershipAndAllowsRetry() async throws {
        let backend = ControlledBackend()
        let controller = LightingController(backend: backend)
        try await controller.refresh()
        backend.failApply = true
        do {
            try await controller.apply(presetID: "demo")
            XCTFail("Expected backend failure")
        } catch {}
        XCTAssertEqual(controller.status, .failed)
        XCTAssertFalse(controller.isRunning)
        backend.failApply = false
        try await controller.apply(presetID: "demo")
        XCTAssertEqual(controller.status, .complete)
        XCTAssertEqual(backend.applyCount, 2)
    }

    func testFailedRefreshPreservesPreviousList() async throws {
        let backend = ControlledBackend()
        let controller = LightingController(backend: backend)
        try await controller.refresh()
        backend.failRefresh = true
        do {
            try await controller.refresh()
            XCTFail("Expected refresh failure")
        } catch {}
        XCTAssertEqual(controller.presets, [backend.sample])
        XCTAssertEqual(controller.status, .failed)
        XCTAssertFalse(controller.isRunning)
    }

    func testOverlappingActionsAreRejectedWithoutStealingStatus() async throws {
        let backend = ControlledBackend()
        let controller = LightingController(backend: backend)
        try await controller.refresh()
        backend.holdApply = true
        let active = Task { try await controller.apply(presetID: "demo") }
        await backend.waitUntilStarted()
        do {
            try await controller.apply(presetID: "demo")
            XCTFail("Expected busy")
        } catch {
            XCTAssertEqual(error as? LightingError, .busy)
        }
        do {
            try await controller.refresh()
            XCTFail("Expected busy refresh")
        } catch {
            XCTAssertEqual(error as? LightingError, .busy)
        }
        XCTAssertEqual(controller.status, .running)
        XCTAssertTrue(controller.isRunning)
        XCTAssertEqual(backend.applyCount, 1)
        backend.release()
        try await active.value
        XCTAssertEqual(controller.status, .complete)
        XCTAssertFalse(controller.isRunning)
    }

    func testCancellationReleasesOwnership() async throws {
        let backend = ControlledBackend()
        let controller = LightingController(backend: backend)
        try await controller.refresh()
        backend.holdApply = true
        let active = Task { try await controller.apply(presetID: "demo") }
        await backend.waitUntilStarted()
        active.cancel()
        backend.release()
        do {
            try await active.value
            XCTFail("Expected cancellation")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
        XCTAssertEqual(controller.status, .failed)
        XCTAssertFalse(controller.isRunning)
        backend.holdApply = false
        try await controller.apply(presetID: "demo")
        XCTAssertEqual(controller.status, .complete)
    }
}
