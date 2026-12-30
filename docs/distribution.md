# Distribution and updates for OpenNaga

**Status** — OpenNaga 0.1.0 has a local DMG packager and a GitHub Actions workflow. Preview builds use ad hoc signing. The Developer ID release path still needs credentials and an end-to-end rehearsal. Sparkle integration and the update feed are planned.

## Build a preview DMG

- **GitHub Actions** — Open [Build OpenNaga DMG](https://github.com/ivan-angjelkoski/OpenNaga/actions/workflows/dmg.yml), choose **Run workflow** on `main`, then download the **OpenNaga-arm64-preview** artifact from the completed run. Extract the artifact to find the DMG and SHA-256 file. Artifacts expire after seven days.
- **On a Mac** — Install the [build dependencies](../README.md#build-from-source) and run `./package-dmg.sh`. It builds in a temporary folder and leaves any running development copy alone. Verify the output with `(cd dist && shasum -a 256 -c *-preview.dmg.sha256)`.

Both routes build an Apple silicon DMG containing OpenNaga.app and a shortcut to Applications. The packager mounts the image read-only and verifies the link, a copied app's signature and its executable. It runs the copied executable in isolated smoke mode before creating the checksum. This requires a graphical macOS session. A preview is for packaging tests. Gatekeeper may block downloaded previews. Use the signed release process below for distribution.

[Check OpenNaga](../.github/workflows/ci.yml) runs the native tests, check, lint and preview DMG verification on branch pushes and pull requests. It uses read-only repository access and no release environment or signing secrets. See the [hardware checklist](pre-pr-testing.md) for manual coverage.

## Set up signing once

A GitHub account is enough for the preview workflow. For public releases, a [Developer ID Application certificate](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/) identifies the publisher and [Apple notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) enables Gatekeeper to check the download. No App Store listing is needed.

1. Check for an existing [Apple Developer Program membership](https://developer.apple.com/programs/enroll/). The Account Holder can create the certificate in Xcode or in Certificates, Identifiers & Profiles. Select **Developer ID Application** for the app and DMG. Install the certificate on the Mac that created the signing request and verify the private key is present in Keychain Access. Run `security find-identity -v -p codesigning` to see the full identity name.
2. Find the Team ID under Membership details in the developer account. Generate a dedicated [app-specific password](https://support.apple.com/en-us/102654) for notarization. Keep the Apple Account password and two-factor codes out of the build.
3. Choose where to sign. **Local signing** keeps the private key on the Mac. **GitHub signing** requires exporting a password-protected copy of that key and certificate to GitHub environment secrets. Never put credentials in a commit, issue, workflow input or build log.

### Option A — Sign locally

Save the notarization credentials through the interactive Keychain prompt. Set the identity to the full name shown by `security find-identity`. The release command uploads the signed DMG to Apple and leaves the verified result in `dist/` for manual upload to a GitHub release draft.

```sh
xcrun notarytool store-credentials OpenNaga
export OPENNAGA_DEVELOPER_ID='Developer ID Application: Your Name (TEAMID)'
export OPENNAGA_NOTARY_PROFILE=OpenNaga
./package-dmg.sh --release
```

### Option B — Sign in GitHub Actions

In repository **Settings → Environments**, configure an environment named `release`. Restrict deployments to reviewed `v*` tags and configure required reviewers before adding secrets. Protect who can create those tags. Keep the separate `preview` environment empty. Follow [GitHub's environment guidance](https://docs.github.com/en/actions/reference/workflows-and-actions/deployments-and-environments) and [certificate handling instructions](https://docs.github.com/en/actions/how-tos/deploy/deploy-to-third-party-platforms/sign-xcode-applications).

Export the Developer ID Application identity with its private key from **Keychain Access → My Certificates** into a password-protected .p12 file outside the checkout. Set these six **environment secrets** only in `release`.

| Secret | Value |
| --- | --- |
| `DEVELOPER_ID_NAME` | Full identity name including the team in parentheses |
| `DEVELOPER_ID_P12_BASE64` | Base64 of the exported .p12 file |
| `DEVELOPER_ID_P12_PASSWORD` | Password chosen during export |
| `APPLE_ID` | Apple Account email used for notarization |
| `APPLE_TEAM_ID` | Developer team identifier |
| `APPLE_APP_SPECIFIC_PASSWORD` | Dedicated app-specific password |

For example, from a trusted Mac at the repository root, send the certificate directly without printing it.

```sh
base64 -i /path/to/DeveloperID.p12 | gh secret set DEVELOPER_ID_P12_BASE64 --env release
```

Review the tagged commit, increment the version and build number, then push a tag matching the app version (for example, `v0.2.0`). A tag triggers signing on a GitHub-hosted macOS runner using a temporary Keychain. The workflow stops on a version mismatch or failed verification. A separate job creates a **draft** release with the DMG and its checksum. Only that job receives repository write access. Check the download and add release notes before manually publishing. Pushing a tag does not publish a release.

## Planned installation and update experience

1. Download the Apple silicon DMG from [GitHub Releases](https://github.com/ivan-angjelkoski/OpenNaga/releases), open it, drag OpenNaga.app to Applications, eject the image and launch from Applications. Explain Input Monitoring and Accessibility before requesting either. Keep **Start at login** optional.
2. Open **Updates** below the sidebar's login switch to see the installed version, **Check for Updates…**, and **Check automatically**. Check once a day by default while running. The switch can turn off scheduled checks without disabling manual checks.
3. Show the available version and release notes. Users can install, defer or skip. **Require an explicit choice to install every update.** Background checks must never interrupt mouse input. Show offline errors on manual checks and retry later for scheduled checks.
4. On approval, let Sparkle verify and install the download. Before quitting, resolve unsaved edits, cancel macros, release any synthetic keys and stop the event tap and HID queues. Keep the saved remapping preference intact. Relaunch once and restore the profile and plate. Deferring or cancelling must leave the current session usable.

## 1. Prepare a release build

- Target macOS 15+ on arm64 initially. Test the oldest supported macOS and the current version. Verify that the packaged binary has no imports of `CGEventCopyIOHIDEvent` or `IOHIDEventGetSenderID`. Check that unrecognized input passes through unchanged. Verify all three plates on hardware and label unverified device controls in the release notes.
- Keep the local development bundle ID `local.ivan.Naga` for existing builds. Release builds use `io.github.ivan-angjelkoski.OpenNaga`. Keep that ID and the signing team consistent. Keep reading `~/Library/Application Support/Naga/profiles.json`. Back up profiles before any schema change. Document a one-time transition from local builds, including quitting the old copy and checking login registration and privacy permissions. A different signing identity may require fresh grants.
- Use `./package-dmg.sh --release` from a clean checkout. Match `package.blood` and `CFBundleShortVersionString` to the release tag (for example, `v0.2.0`). Increase the numeric `CFBundleVersion` on every published build. Keep development builds off the production feed.
- Obtain a **Developer ID Application** identity and configure a local notarytool Keychain profile. Keep the development script for local testing. Never expose signing credentials to pull requests or put private keys in Git. Follow [Apple’s notarization guide](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

## 2. Integrate Sparkle 2 from Blood

Pin a tested stable Sparkle 2 release supporting signed feeds (2.9 or later). Verify its download, retain the license and embed the framework under `Contents/Frameworks`, preserving symlinks. Load it explicitly with NSBundle from the app's private frameworks directory before looking up its Objective-C classes. Verify loading on a clean Mac with hardened runtime enabled. See [Sparkle’s integration guide](https://sparkle-project.org/documentation/).

Use Blood's existing Objective-C runtime calls in a new `src/updates.blood`. Retain one `SPUStandardUpdaterController` for the app lifetime on the main thread. Wire the manual action to `checkForUpdates:`, respect `canCheckForUpdates`, and route preference changes through Sparkle's updater. Test dialogs and quit handling with the custom AppKit event pump and the editor closed. Disable updater initialization during smoke tests. If initialization fails, report it in Updates and keep remapping available.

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
2. The packager creates a compressed APFS disk image, signs the DMG and submits it to Apple with `notarytool`. After acceptance it staples and validates the ticket, checks the DMG with Gatekeeper and verifies the copied app. Test the downloaded DMG on another Mac before launch.
3. When Sparkle is integrated, use its `generate_appcast` on the **final stapled DMG**. The same DMG will serve downloads and in-app updates. Include the build number, display version, minimum OS, architecture and embedded notes. Use a version-specific URL such as `releases/download/v0.2.0/OpenNaga-0.2.0-arm64.dmg` under the repository URL. Sign the final XML after all edits and verify both signatures using the embedded public key. Follow [Sparkle's publishing guide](https://sparkle-project.org/documentation/publishing/).
4. Add the signed `appcast.xml` to the draft alongside the DMG and checksum. This step is still manual. Preserve entries for supported older systems. Publish only after the upgrade rehearsal passes. Every stable release after Sparkle ships must carry the feed because the [latest release link](https://docs.github.com/en/repositories/releasing-projects-on-github/linking-to-releases) moves. Keep prereleases separate. Verify the public feed redirect, archive hash, signature and upgrade after publishing.
5. If a release fails, direct the latest link back to a tested release with a valid feed. Ship a corrected build with a higher build number for affected users. Keep previous downloads and document manual recovery.

## 4. Rehearse before launch

Use two signed, notarized builds on a staging feed. The first public build must already contain the updater and its public key. Existing source-preview users install that build manually once.

| Test | Required result |
| --- | --- |
| Fresh download on a second Mac | Gatekeeper accepts the app, permissions are explained and the Trinity connects. |
| Scheduled check, manual check, opt-out | Nothing installs without confirmation. Manual checks work even when scheduling is off. |
| Approve build N → N+1 | One relaunch, one login item, same mappings and theme. Both paused and enabled states persist. Test with the mouse disconnected and reconnected. |
| Cancel, defer, skip, offline or interrupted download | The working app stays available. Keyboard digits and mouse shortcuts keep working. |
| Altered DMG, invalid feed signature, older or incompatible build | No unsafe installation. The user can recover without deleting profiles. |
| Reboot after upgrade | Verify login, permission status, buttons 1 and 2 switching Spaces and ordinary keyboard input. |
