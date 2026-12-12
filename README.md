# Studio Lights sample

A small Swift example of command ownership for a studio-lighting controller. Run it without lights, credentials, configuration or external packages.

## Run

Requires a Swift 6.0 or newer toolchain.

```sh
swift run studio-lights-demo
swift test
```

Expected demo output:

```text
Studio Lights: simulated control only
Available: Demo Recording
Available: Demo Lights Off
Applied: Demo Recording (in memory)
Applied: Demo Lights Off (in memory)
Final status: complete
No hardware or network access occurred.
```

The sample writes build artifacts inside `.build`. Its runtime backend only holds fictional preset state in memory. It does not execute scripts, inspect local configuration, read environment variables, open a network connection or call Bluetooth APIs.

## What to review

- `LightingController` is the single command owner, isolated to the main actor. Async suspension permits UI responsiveness, while a guard prevents a second action from taking ownership.
- `LightingBackend` separates orchestration from the implementation that would talk to devices.
- `defer` releases ownership after an operation. A failure retains the previous preset list and allows another attempt.
- Invalid preset identifiers never reach the backend. Backend diagnostic messages are not stored in visible status.
- Tests cover overlapping actions, a backend failure followed by recovery, preservation of prior data, invalid identifiers, cancellation and the complete simulated sequence.

## Relationship to the working tool

The original Studio Lights tool uses a native macOS helper shared by menu actions, Siri/App Intents and Stream Deck, with local scripts for the lighting integration. This package was prepared as a portfolio adaptation of its `LightsMenuModel` command-state pattern.

Retained: one async operation at a time, visible progress/completion/failure state and shared command ownership.

Changed for this sample: injected backend, fictional presets, typed status, explicit unknown-preset handling and isolated tests. Hardware integrations, local process execution, file paths, device data, vendor configuration, HTTP endpoints, UI adapters and original Git history are omitted. No vendor code or SDK is bundled.

These tests demonstrate the sample's control behavior. They do not verify physical lighting, Siri, the original menu app or Stream Deck. The mock is not a hardware simulator.

Developed with AI-assisted coding and review. [Project context](https://github.com/tfraley/project-showcase/blob/main/projects/studio-lights.md).

## Rights

Copyright © 2026 Thomas Fraley. All rights reserved. This is a source-visible portfolio sample; no open-source license is granted. GitHub's platform terms still apply to public viewing and forking.
