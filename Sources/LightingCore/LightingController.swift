public struct LightingPreset: Equatable, Sendable {
    public let id: String
    public let name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

/// A narrow boundary: the sample never imports a vendor or hardware implementation.
@MainActor
public protocol LightingBackend {
    func presets() async throws -> [LightingPreset]
    func apply(_ preset: LightingPreset) async throws
}

public enum LightingError: Error, Equatable {
    case busy
    case unknownPreset
}

public enum LightingStatus: Equatable, Sendable {
    case ready
    case running
    case complete
    case failed
}

/// Adapted from the studio menu model's single-owner, async command pattern.
@MainActor
public final class LightingController {
    public private(set) var presets: [LightingPreset] = []
    public private(set) var status: LightingStatus = .ready
    public private(set) var isRunning = false
    private let backend: any LightingBackend

    public init(backend: any LightingBackend) {
        self.backend = backend
    }

    public func refresh() async throws {
        try await perform {
            // Keep the previous usable list if the backend fails.
            self.presets = try await self.backend.presets()
        }
    }

    public func apply(presetID: String) async throws {
        // Check ownership before validation so an overlapping request cannot
        // change the status owned by the command already in progress.
        guard !isRunning else { throw LightingError.busy }
        guard let preset = presets.first(where: { $0.id == presetID }) else {
            throw LightingError.unknownPreset
        }
        try await perform {
            try await self.backend.apply(preset)
        }
    }

    private func perform(_ action: () async throws -> Void) async throws {
        guard !isRunning else { throw LightingError.busy }
        isRunning = true
        status = .running
        // Release ownership on success, failure or cooperative cancellation.
        defer { isRunning = false }
        do {
            try Task.checkCancellation()
            try await action()
            status = .complete
        } catch {
            // Keep backend diagnostics out of user-visible state. A real
            // adapter should provide a separate, reviewed diagnostic channel.
            status = .failed
            throw error
        }
    }
}
