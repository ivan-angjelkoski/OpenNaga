# Distribution and updates for OpenNaga

**Status** — The 0.1.0 source preview builds locally. This plan covers the first downloadable release and the first update. The preview has no updater or release feed.

## What users will see

1. Download the Apple silicon ZIP from [GitHub Releases](https://github.com/ivan-angjelkoski/OpenNaga/releases), unzip it and move OpenNaga.app to Applications before launching. Explain Input Monitoring and Accessibility before requesting either. Keep **Start at login** optional.
2. Open **Updates** below the sidebar's login switch to see the installed version, **Check for Updates…**, and **Check automatically**. Check once a day by default while running. The switch can turn off scheduled checks without disabling manual checks.
3. Show the available version and release notes. Users can install, defer or skip. **Require an explicit choice to install every update.** Background checks must never interrupt mouse input. Show offline errors on manual checks and retry later for scheduled checks.
4. On approval, let Sparkle verify and install the download. Before quitting, resolve unsaved edits, cancel macros, release any synthetic keys and stop the event tap and HID queues. Keep the saved remapping preference intact. Relaunch once and restore the profile and plate. Deferring or cancelling must leave the current session usable.

## 1. Prepare a release build

- Target macOS 15+ on arm64 initially. Test the oldest supported macOS and the current version. Replace or safely guard the undocumented sender identification calls in `input.blood` before distribution. If identification fails, leave unrecognized input alone. Verify all three plates on hardware and label unverified device controls in the release notes.
- Keep the local development bundle ID `local.ivan.Naga` for existing builds. For public builds, reserve a stable ID such as `io.github.ivan-angjelkoski.OpenNaga` before the first release and keep the signing team consistent. Keep reading `~/Library/Application Support/Naga/profiles.json`. Back up profiles before any schema change. Document a one-time transition from local builds, including quitting the old copy and checking login registration and privacy permissions. A different signing identity may require fresh grants.
- Add a separate release script with a clean staging directory. Match `package.blood` and `CFBundleShortVersionString` to the release tag (for example, `v0.2.0`). Increase the numeric `CFBundleVersion` on every published build. Keep development builds off the production feed.
- Obtain a **Developer ID Application** identity and configure a local notarytool Keychain profile. Keep the development script for local testing. Start with releases built on a trusted Mac. Never expose signing credentials to pull requests or put private keys in Git. Follow [Apple’s notarization guide](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

## 2. Integrate Sparkle 2 from Blood

Pin a tested stable Sparkle 2 release supporting signed feeds (2.9 or later). Verify its download, retain the license and embed the framework under `Contents/Frameworks`, preserving symlinks. Load it explicitly with NSBundle from the app's private frameworks directory before looking up its Objective-C classes. Verify loading on a clean Mac with hardened runtime enabled. See [Sparkle’s integration guide](https://sparkle-project.org/documentation/).

Use Blood's existing Objective-C runtime calls in a new `updates.blood`. Retain one `SPUStandardUpdaterController` for the app lifetime on the main thread. Wire the manual action to `checkForUpdates:`, respect `canCheckForUpdates`, and route preference changes through Sparkle's updater. Test dialogs and quit handling with the custom AppKit event pump and the editor closed. Disable updater initialization during smoke tests. If initialization fails, report it in Updates and keep remapping available.

Use these [Sparkle defaults](https://sparkle-project.org/documentation/customization/) in release builds.

| Setting | Value |
| --- | --- |
| SUEnableAutomaticChecks / SUScheduledCheckInterval | true / 86400 seconds |
| SUAutomaticallyUpdate / SUAllowsAutomaticUpdates | false / false |
| SUEnableSystemProfiling | false |
| SUVerifyUpdateBeforeExtraction / SURequireSignedFeed | true / true |
| SUPublicEDKey | Public key from Sparkle's generate_keys |
| SUFeedURL | `https://github.com/ivan-angjelkoski/OpenNaga/releases/latest/download/appcast.xml` |

Generate the signing key once. Keep the private key in Keychain with an encrypted offline backup. Test key recovery before shipping. Disclose requests to GitHub in the app's privacy notes. Never attach mappings, keystrokes, device identifiers or app profiles to update requests.

## 3. Publish each stable version

1. Run native tests, check, lint and the UI smoke test from a clean checkout. Stage the app with Sparkle. Sign nested helpers and framework components inside out, preserving required entitlements, then sign the app with Developer ID Application, hardened runtime and a secure timestamp. Verify with `codesign --verify --deep --strict`.
2. Archive the signed app with `ditto -c -k --sequesterRsrc --keepParent`. Submit the ZIP with `xcrun notarytool submit` using the Keychain profile and `--wait`. Stop unless accepted. Staple the ticket to the app, validate with `xcrun stapler validate` and assess with `spctl --assess --type execute`. Create a fresh ZIP of the stapled app and verify an extracted copy.
3. Compute SHA-256 and use Sparkle's `generate_appcast` on the **final ZIP**. Start with full archives only. Include the build number, display version, minimum OS, architecture and embedded notes. Use immutable, version-specific URLs such as `releases/download/v0.2.0/OpenNaga-0.2.0-arm64.zip` under the repository URL. Sign the final XML after all edits and verify both signatures using the embedded public key. Follow [Sparkle's publishing guide](https://sparkle-project.org/documentation/publishing/).
4. Upload the ZIP, checksum and signed `appcast.xml` to a draft release. Preserve entries for supported older systems. Publish only after the upgrade rehearsal passes. Every stable release must carry the feed because the [latest release link](https://docs.github.com/en/repositories/releasing-projects-on-github/linking-to-releases) moves. Keep prereleases separate. Verify the public feed redirect, archive hash, signature and upgrade after publishing.
5. If a release fails, direct the latest link back to a tested release with a valid feed. Ship a corrected build with a higher build number for affected users. Keep previous downloads and document manual recovery.

## 4. Rehearse before launch

Use two signed, notarized builds on a staging feed. The first public build must already contain the updater and its public key. Existing source-preview users install that build manually once.

| Test | Required result |
| --- | --- |
| Fresh download on a second Mac | Gatekeeper accepts the app, permissions are explained and the Trinity connects. |
| Scheduled check, manual check, opt-out | Nothing installs without confirmation. Manual checks work even when scheduling is off. |
| Approve build N → N+1 | One relaunch, one login item, same mappings and theme. Both paused and enabled states persist. Test with the mouse disconnected and reconnected. |
| Cancel, defer, skip, offline or interrupted download | The working app stays available. Keyboard digits and mouse shortcuts keep working. |
| Altered ZIP, invalid feed signature, older or incompatible build | No unsafe installation. The user can recover without deleting profiles. |
| Reboot after upgrade | Verify login, permission status, buttons 1 and 2 switching Spaces and ordinary keyboard input. |
