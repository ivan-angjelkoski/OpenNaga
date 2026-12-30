# OpenNaga testing before a PR

Record the commit, macOS version, plate and result for each check. Mark unavailable hardware as untested. Keep profile files and raw input out of PRs.

## Prepare the test build

1. Save any work in other apps. Use disposable text in TextEdit and start with at least three Spaces. Check that the physical Control–Left and Control–Right shortcuts work.
2. From the repository root, run the checks below. Use the same development identity as your working copy. Smoke mode uses temporary settings and never enables remapping.
3. **Quit the old copy with its power icon or ⌘Q before opening the test app.** Closing the window keeps the old remapper running. Older builds lack the shared lock. The two builds share settings, so note your assignments before changing them. A local backup of `~/Library/Application Support/Naga/profiles.json` is useful.
4. Open `build/OpenNaga.app`. Keep your login item pointed at its normal location. If you switch back, quit the test copy first.

```sh
blood test --engine native
blood check
blood lint
./build.sh build/OpenNaga.app
./build/OpenNaga.app/Contents/MacOS/OpenNaga --smoke
./package-dmg.sh --preview
(cd dist && shasum -a 256 -c *-preview.dmg.sha256)
```

## Start with the 12-button plate

- [ ] **Spaces and ordinary keys.** From the middle Space, press 1, then 2. Each press moves once with no digit or cursor jump. Type 1, 2 and 4 on the keyboard's top row. Each digit should type normally.
- [ ] **Hex.** Assign Right Option to 4. Hold for three seconds while speaking, then release. Recording should last for the hold and stop on release. Test a tap and another hold. Confirm physical Right Option still works and the keyboard still types 4.
- [ ] **Menus and panels.** Hold a mapped button, open the Action menu or Add app profile, release the button and use the keyboard in the panel. Repeat in a confirmation dialog. No stuck keys, typing delays, delayed macros or loss of remapping after dismissing it.
- [ ] **Overlapping keys.** Set a spare button such as 3 to Disabled. Hold it, press and release keyboard 3, then release the mouse. Only the keyboard types a digit. Repeat with the keyboard held first. Test a separate numeric keypad only if one is available.
- [ ] **Profile switch.** Give the same spare button Default in a second app. Hold it in the first app, switch to the second and wait past key repeat. No repeated digits should escape. Release and press again to get the second app's action. Repeat with 4 held and different modifier assignments.
- [ ] **Stop and restart.** While holding 4, click Pause and release promptly. Check Hex stops and a plain letter types normally. Re-enable, then repeat with Quit and a plate change. Try a longer hold past the 1.2-second cleanup window. Report any stuck modifier. Reopen and verify paused or enabled state is restored.
- [ ] **Recovery.** Disconnect while holding 4, reconnect and wait for automatic recovery. Repeat with the editor hidden and after sleep. Check that one press still causes exactly one action. If a modifier stays active, unplug the Trinity, release the physical modifier and reconnect.
- [ ] **Crash recovery.** With no keys held and 4 mapped, force quit only the test app, then immediately reopen the same build. Pause and verify 4 returns to its original behavior. Re-enable and check Hex. A forced exit can leave the modifier active until a restart or replug.
- [ ] **Secure input.** Enable Terminal's Secure Keyboard Entry in an empty test session. Try a harmless shortcut. No synthetic shortcut or delayed action should run. Original input and native HID mappings may still reach macOS. Restore the previous setting. Never use a real password for this test.

## Other plates and system checks

- [ ] Select the 7-button and 2-button plates manually as you swap them. Verify Spaces, Default, Disabled, a custom shortcut and an unrelated mouse's side buttons. On the pair, map Left Shift. Hold it together with physical Left Shift, testing both press orders and both release orders. Capitalization should last until both are released. Unplug during a hold and check recovery.
- [ ] Test a two-step macro, then interrupt it with another button. Check Show Desktop with F11 configured, Home and End. Try Select All and Undo on French AZERTY or German QWERTZ in a disposable document. Verify ⌘W and ⌘Q in the editor. Unavailable commands should display a message and send nothing.
- [ ] With the editor hidden, check rapid typing and remapping during a device read and under CPU load. Check that reopening the editor still works. Restore any assignments you changed. Test hardware writes only when prepared to change the setting. Static color replaces the previous effect.
- [ ] Test an ordinary Quit from Activity Monitor or an Apple event. Test login and logout with **this build at the registered path**. It should start quietly and resume only if enabled. Missing permissions should be actionable without repeated prompts. Check fast user switching and permission revocation on a test account.
- [ ] Try opening a second updated build. The second process should exit without changing the profile or doubling actions. If testing with another mapping tool, verify its pre-existing Trinity mapping survives OpenNaga startup and exit.

## Separate release checks

Before public distribution, run the protected Developer ID and notarization workflow on a reviewed release candidate. Verify the downloaded draft on clean Apple silicon Macs running macOS 15 and the current macOS. Check Gatekeeper, hardened runtime, privacy grants, login, upgrade from a local build and all three plates. Confirm the build number increased and the release environment restricts tags and requires review. See [distribution](distribution.md). A preview DMG does not establish release readiness.
