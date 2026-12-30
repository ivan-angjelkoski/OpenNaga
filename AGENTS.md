# OpenNaga contributor guide

OpenNaga is a macOS menu bar utility for a wired Razer Naga Trinity (USB 1532:0067). The current target is Apple silicon and macOS 15 or later.

## Repository layout

- Run Blood 0.0.25 at the repository root. Keep `package.blood`, the FFI allowlist and framework links there. Application code lives in `src/` under the shared `opennaga` namespace. Use Blood's existing FFI for native APIs.
- `src/app.blood` owns startup, the event loop, configuration loading and the smoke test. `src/model.blood` defines profiles, bindings, validation and defaults.
- `src/mac.blood` provides AppKit runtime calls. `src/main.blood`, `src/ui.blood` and `src/settings.blood` render the editor. `src/login.blood` handles SMAppService.
- `src/input.blood` and `src/keypad.blood` handle input filtering on every plate. `src/engine.blood` services queues and timed actions. `src/lifecycle.blood` owns launch, termination and the single-instance lock. `src/ownership.blood` verifies recovery records. `src/layout.blood` resolves named commands. `src/shortcuts.blood` manages key selection and modifier transitions. Keep button releases paired with the key chosen at press time, including across changes to the active profile. `src/native_keys.blood` manages the Trinity’s per-service modifier mappings. Verify both keypad services at the matched USB location before writing, leave pre-existing mappings alone and remove only OpenNaga’s own mappings on teardown. `src/hid.blood` and `src/device.blood` handle device discovery and reports.
- `assets/` contains app resources. `docs/` contains public screenshots and the [distribution plan](docs/distribution.md). Generated screenshots in `design/`, app bundles and `dist/` are local outputs.

## Build and test

Use `blood test --engine native` during development. Add tests alongside the relevant Blood code. After changes to the app or build, run the following from the root.

```sh
blood test --engine native
blood check
blood lint
./build.sh
./OpenNaga.app/Contents/MacOS/OpenNaga --smoke
```

Quit any running copy before rebuilding it in place. To leave a working copy alone, use `OPENNAGA_SIGN_IDENTITY=- ./build.sh build/OpenNaga.app` and run the smoke executable from that bundle. Smoke mode uses a temporary profile and needs a graphical macOS session. It must never enable remapping, change login items or write to the device. Report [hardware checks](docs/pre-pr-testing.md) separately from automated tests.

For packaging changes, run `./package-dmg.sh --preview` and verify the checksum from `dist/`. The manual [Actions workflow](.github/workflows/dmg.yml) exercises the same preview on a hosted Mac. Keep compiler versions and archive checksums in sync when upgrading Blood.

## Behavior to preserve

- Keep the local bundle ID and `~/Library/Application Support/Naga/profiles.json` compatible with existing installations. Test migrations on copies. Preserve per-app and per-plate assignments, the remapping preference and login behavior.
- Filter only input attributed to the selected Trinity. Leave ordinary keyboard input, held modifiers and unrelated devices alone. Release taps, queues and synthetic inputs on pause, disconnect and exit. Never log raw keystrokes.
- Keep plate selection explicit. Verify buttons 1 and 2 switch Spaces without typing digits, and physical keyboard digits still work. Document which plates were actually tested.
- Keep hardware writes behind explicit user actions. Static lighting replaces the previous effect. Do not assume that brightness can be read back.
- Generate public screenshots with test profiles. Keep credentials, real profiles, exported signing keys, local paths and personal screenshots out of commits.

## Releases

Read [docs/distribution.md](docs/distribution.md) before changing signing, packaging or updates. Keep the marketing version in `package.blood` and `Info.plist` aligned. Increase `CFBundleVersion` for each public build. A version tag starts signing and notarization and can create a release draft. Keep preview runs free of release secrets. Treat tagging and publishing as separate release actions from a normal branch push.

Sparkle integration is planned. Preserve daily checks with an opt-out, manual checks and explicit consent before each installation when implementing it.
