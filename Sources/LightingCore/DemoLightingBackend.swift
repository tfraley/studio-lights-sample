/// Fictional data only. This backend cannot reach lights, files or a network.
@MainActor
public final class DemoLightingBackend: LightingBackend {
    public private(set) var appliedPresetIDs: [String] = []

    public init() {}

    public func presets() async throws -> [LightingPreset] {
        [
            LightingPreset(id: "demo-record", name: "Demo Recording"),
            LightingPreset(id: "demo-off", name: "Demo Lights Off")
        ]
    }

    public func apply(_ preset: LightingPreset) async throws {
        guard try await presets().contains(preset) else {
            throw LightingError.unknownPreset
        }
        appliedPresetIDs.append(preset.id)
    }
}
