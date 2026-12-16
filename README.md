# Foldlet 2.0

Foldlet keeps your Mac’s menu bar clear by moving the apps you choose into a small drawer below it. Keep everyday icons in sight and tuck the rest behind a single arrow, even on a MacBook with a notch.

**No account or sign-in required.** Foldlet runs locally, works offline, and sends no analytics. It does not record your screen.

[Download Foldlet 2.0 for Apple silicon](https://github.com/YoyoLin008/Foldlet/releases/download/v2.0.0/Foldlet.zip) · [Release notes](https://github.com/YoyoLin008/Foldlet/releases/tag/v2.0.0)

## Compatibility

- The downloadable app requires **Apple silicon** and **macOS 27.0 or later**. It has been tested on **macOS 27.3**.
- Foldlet 2.0 uses a Simplified Chinese interface. The steps below identify the controls by position and icon.
- Foldlet manages third-party apps. To change system icons such as Wi-Fi or Sound, use **System Settings → Menu Bar**.

## Get started

1. Unzip `Foldlet.zip`, move `Foldlet.app` to **Applications**, and open it. If you’re upgrading, quit the old copy first and replace it.
2. Click the large button in the center of the setup window. Select `group.com.apple.controlcenter.plist` so Foldlet can read and update menu bar visibility. If the file picker opens elsewhere, press **Shift + Command + G** and paste the path below.

   ```text
   ~/Library/Group Containers/group.com.apple.controlcenter/Library/Preferences/group.com.apple.controlcenter.plist
   ```

3. Turn on the switch next to each app you want to tuck away. Leave the switch off to keep an icon in the menu bar.
4. Close the settings window. Click the **arrow** in the menu bar or press **Control + Option + M** to open the drawer. The arrow turns downward when the drawer is open.

The drawer shows one icon per running app you’ve selected. If an app has several menu bar icons, Foldlet hides them together.

## Using the drawer

| Action | What happens |
| --- | --- |
| Click an app icon | Opens the app. For a menu bar utility, its original icon appears in the menu bar for 15 seconds so you can use its menu. |
| Right-click an icon | Choose to open the app, reveal its icon temporarily, or move it back to the menu bar. |
| Click the gear or right-click the arrow | Opens settings so you can change which apps appear in the drawer. |
| Press **Esc** or click outside | Closes the drawer. |

**Accessibility access is optional.** With permission, Foldlet can try to open an app’s original menu directly. Support varies by app. You can use the drawer without granting this permission.

## Restore your icons

Quit Foldlet using the button in the upper-right corner of its settings window. Foldlet restores your icons and remembers your choices for the next launch. It doesn’t add itself to your login items. To uninstall, quit first, then move `Foldlet.app` to the Trash.

Foldlet updates an internal Control Center preferences file whose format may change with macOS updates. Avoid changing the same icon in Foldlet and System Settings at the same time. If an icon stays hidden after a forced quit or system update, re-enable the app under **System Settings → Menu Bar → Menu Bar Controls**.

## Build from source

The downloadable app is signed locally and has not been notarized by Apple. If macOS blocks the download, you can build it locally with Xcode Command Line Tools. Run this command from the repository root.

```sh
./build.sh
```

The script runs the preferences and drawer layout tests, builds the app in a temporary directory, and creates `Foldlet.zip` in the repository root. It leaves your installed copy untouched.
