# OpenNaga

Customize a wired **Razer Naga Trinity** (USB `1532:0067`) on macOS. Assign thumb buttons to switch Spaces, record shortcuts or macros, and keep separate layouts for each app and side plate. OpenNaga runs in the menu bar and is written in Blood.

**0.1.0 is a source preview** for Apple silicon targeting macOS 15 or later. [Build locally](#build-from-source) to try it. You can also [build a preview DMG](docs/distribution.md#build-a-preview-dmg) locally or in GitHub Actions. Public downloads and in-app updates are [planned](docs/distribution.md).

![OpenNaga showing the two-button plate with Previous Space and Next Space](docs/device.png)

## Getting started

Open `OpenNaga.app`. The first launch uses the dark appearance and the two-button layout. The sun or moon at bottom left switches themes. The mouse icon in the menu bar reopens the editor. Closing the window keeps OpenNaga running. Use the power icon or ⌘Q in the window to quit.

## Startup and remapping

Use **Start at login** in the sidebar to register the signed app with macOS Login Items. Its state comes from [SMAppService](https://developer.apple.com/documentation/servicemanagement/smappservice/mainapp). If macOS requires approval, use **Review**. Keep the application bundle at its registered location. A recognized login launch stays in the menu bar unless input permissions need attention.

**Enable remapping** saves the enabled state after the mouse connects successfully. **Pause remapping** saves the paused state. Quitting or disconnecting does not erase this preference. With remapping enabled, OpenNaga tries to restore the selected layout when it launches or when the mouse reconnects. Temporary connection failures retry automatically with increasing delays up to 16 seconds. Missing permissions require user action. During Secure Keyboard Entry, OpenNaga suspends synthetic shortcut playback. macOS may still receive original input or native modifiers.

## Set up Spaces

1. Select the attached plate manually. Changing plates reopens the appropriate input interfaces if remapping was enabled. The initial assignments use the rear and front buttons on the pair, or 1 and 2 on a numbered plate, for Previous Space and Next Space. The Spaces preset restores those assignments.
2. OpenNaga sends a Control press, the arrow key with the Mac arrow flags, then Control release. If you are already holding Control, OpenNaga leaves it held. Verify that Control–Left and Control–Right move between desktops on your Mac. You can change the shortcut under System Settings → Keyboard → Keyboard Shortcuts → Mission Control, or record your existing shortcut in OpenNaga.
3. Select **Enable remapping**. macOS may require Input Monitoring for recognizing device input and Accessibility for sending shortcuts. Follow the prompts for OpenNaga, quit and reopen it if needed, then enable again. Use the same development identity on each build. If macOS retains a grant for an older signature, quit OpenNaga and remove and re-add its entry in both privacy panels. New profiles from older app versions start paused until you enable remapping once.
4. Test from a middle desktop. One press should move one Space. Check that typing 1 and 2 on a physical keyboard still works and that the thumb buttons don't also type digits or change browser history. Pause if you see duplicate or missed inputs.

![The 12-button editor with Spaces assigned to buttons 1 and 2](docs/grid.png)

## Editing

Choose a button and select an action, then click **Apply**. Use **Record shortcut** to type a combination or press and release a single modifier. Escape cancels recording.

If a shortcut already triggers another app, click **Choose keys…** to assign it without typing it. Under **Single modifier**, select the left or right Control, Option, Shift or Command key. For example, **Button 4 → Choose keys… → Right Option → Apply** lets a dictation app use the mouse button for push-to-talk. OpenNaga holds the key for as long as the button is down. A quick click sends a tap. Under **Shortcut**, select any combination of modifiers and then a key on the US layout. These combinations use the modifier family without a left or right distinction.

On numbered plates, OpenNaga maps standalone modifiers directly on the Trinity’s two macOS keypad services. This lets apps that check the state of a held key, including Hex, receive a continuous press. OpenNaga leaves existing device mappings alone and uses synthetic shortcut events if native mapping is unavailable. This fallback may not work for push-to-talk.

Pause or quit to remove OpenNaga’s native mapping. Release held buttons first when possible. After a crash, relaunch OpenNaga. It checks the boot session, USB location, both device service IDs and the exact mapping before removing unchanged entries. Unplug and reconnect if a modifier remains active. The mapping is local to macOS and does not change the mouse firmware.

Named letter and bracket actions use the active keyboard layout. If a command has no matching key, such as Back or Forward on some layouts, OpenNaga skips it and suggests recording a shortcut. Recorded shortcuts and macros keep physical key positions. Their labels use US positions.

![Clicking Right Option or building a shortcut in OpenNaga](docs/keyboard.png)

**Default** stages the mouse's original behavior. **Disabled** blocks an identified press. The Macros tab lets you assign up to eight keystrokes with a fixed 100 ms interval. Another button press replaces a running sequence. Changes to a draft are lost when selecting a different button, tab or profile.

**Add app profile** copies the current All Apps layouts for an application. The profile takes effect when that application is frontmost. Edit Profile chooses what to edit, independent of Active Profile. Each profile has separate mappings for all three plates. Changes are saved locally in `~/Library/Application Support/Naga/profiles.json`. Host mappings require OpenNaga to be running. Pause or quit for the original behavior.

## Lighting

Choose a swatch, then click **Set static color** to replace the current effect. Brightness is separate. Pick a level and click **Set brightness**. The Trinity tested here rejected the brightness query with USB status 3. Its brightness control is therefore write-only, consistent with [OpenRazer’s Trinity notes](https://github.com/openrazer/openrazer/issues/541). The panel shows the last setting acknowledged this session. It cannot restore a previous effect. Nothing is written to the lights automatically at startup.

## Build from source

Install the Xcode Command Line Tools and Blood 0.0.25. Clone the repository and run these commands from its root. Quit any running instance before rebuilding.

`build.sh` uses the signing identity in `OPENNAGA_SIGN_IDENTITY` or the ignored local file `.signing-identity`. Without either it signs ad hoc. For repeated local builds, use a consistent Apple Development identity to help macOS recognize the app across builds.

```sh
blood test --engine native
blood check
blood lint
./build.sh
./OpenNaga.app/Contents/MacOS/OpenNaga --smoke
open OpenNaga.app
```

Smoke mode creates a temporary profile, captures the app's own window content under `design/`, checks the plate selectors and profile persistence, then exits. It does not start a global event tap, post input or issue hardware commands.

## Native implementation

[Application source](src/) lives in one Blood package. Run commands at the repository root, where `package.blood` defines the entry point and native frameworks. See [AGENTS.md](AGENTS.md) for the development workflow and the [pre-PR checklist](docs/pre-pr-testing.md) for hands-on tests.

- `src/mac.blood`, `src/ui.blood`, `src/settings.blood` and `src/main.blood` call AppKit through the Objective-C runtime directly from Blood. `src/app.blood` manages the native event loop and saved configuration.
- `src/native_keys.blood` and `src/ownership.blood` manage verified device-specific modifiers. `src/lifecycle.blood` handles quit notifications, SIGTERM and a shared per-user lock across local and release builds.
- `src/shortcuts.blood` and `src/layout.blood` handle the picker, modifier ownership and layout-aware presets.
- `src/input.blood` and `src/keypad.blood` use shared IOKit queues for the Trinity pointer or both keypad interfaces. A session tap matches button codes and timestamps on both press and release. It observes modifier transitions to preserve physical holds. Simultaneous identical input within the timing tolerance can be ambiguous. No raw input log or network service is used.
- `src/engine.blood` services HID queues, releases and macros in the default, menu tracking and modal run-loop modes. It drops stale actions after a stall and checks live element values for missing releases.
- `src/hid.blood` handles IOKit discovery and feature reports. `src/device.blood` validates Trinity replies. The protocol references are the [OpenRazer mouse driver](https://github.com/openrazer/openrazer/blob/master/driver/razermouse_driver.c) and [report definitions](https://github.com/openrazer/openrazer/blob/master/driver/razerchromacommon.c).
- The [mouse illustration and app icon prompts](assets/README.md) document the built-in image generation workflow.

## Limits of this build

- Device discovery, enabling and pausing remapping, and switching Spaces with buttons 1 and 2 of the 12-button layout were verified on one Apple silicon Mac. Holding button 4 on the 12-button plate for Right Option worked with Hex push-to-talk. The keyboard’s top-row 4 still typed normally. A separate numeric keypad was not tested. Start at login registration, automatic remapping across an app restart, and cyan static lighting were also verified. The other plates and additional assignments still need physical testing. This version expects mouse buttons 4 and 5, the number row through minus and equals, or keypad digits with minus and plus. Nonstandard onboard assignments may not be recognized. Use Pause for the original behavior. The seven-button ring's positions are illustrative. Plate detection, wheel remapping, onboard profile writes and firmware updates are not implemented.
- For the two-button layout only, sender identification uses the undocumented system symbols CGEventCopyIOHIDEvent and IOHIDEventGetSenderID available on the development Mac. Compatibility with other system versions is unverified. For missing sender IDs the app checks the corresponding physical HID element before handling a press. Numbered plates match a single physical down transition within 8 ms. Simultaneous identical presses on another device or secure input can affect attribution. Disconnecting releases both interfaces.
- DPI and polling controls require a valid read first. Restore uses the first successful reading in this session. Independent X/Y DPI settings are rejected. DPI, polling and brightness writes have not been tested on this mouse.

## License

[MIT](LICENSE). OpenNaga is an independent project unaffiliated with Razer. Razer and Naga are trademarks of their respective owners.
