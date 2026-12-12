import LightingCore

@main
struct LightingDemo {
    @MainActor
    static func main() async throws {
        let backend = DemoLightingBackend()
        let controller = LightingController(backend: backend)
        print("Studio Lights: simulated control only")
        try await controller.refresh()
        for preset in controller.presets {
            print("Available: \(preset.name)")
        }
        try await controller.apply(presetID: "demo-record")
        print("Applied: Demo Recording (in memory)")
        try await controller.apply(presetID: "demo-off")
        print("Applied: Demo Lights Off (in memory)")
        print("Final status: \(controller.status)")
        print("No hardware or network access occurred.")
    }
}
