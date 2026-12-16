<p align="center">
  <img src="docs/images/foldlet.png" width="104" alt="">
</p>
<h1 align="center">Foldlet</h1>
<p align="center">Keep the menu bar icons you use most in sight. Tuck the rest into a drawer below the menu bar.</p>

<p align="center">
  <strong><a href="https://github.com/YoyoLin008/Foldlet/releases/download/v2.1.0/Foldlet.zip">Download Foldlet 2.1 for Mac</a></strong>
  &nbsp; · &nbsp; <a href="#install">Install</a>
  &nbsp; · &nbsp; <a href="#using-the-drawer">Controls</a>
  &nbsp; · &nbsp; <a href="https://github.com/YoyoLin008/Foldlet/releases">Releases</a>
</p>
<p align="center">Apple silicon &nbsp; · &nbsp; macOS 27.0 or later &nbsp; · &nbsp; English and Simplified Chinese</p>

<p align="center">
  <img src="docs/images/preview.png" width="740" alt="Illustration of Foldlet’s downward arrow with five app icons and a settings gear in the drawer below it">
</p>

## Features

- **Choose apps individually.** Hide a chat app or clipboard manager without quitting it. Keep frequently used icons clear of your MacBook’s notch.
- **Open the drawer from the keyboard.** Press <kbd>Control</kbd> + <kbd>Option</kbd> + <kbd>M</kbd> to reach your hidden apps.
- **Bring an icon back for 15 seconds.** Use its original menu, then let Foldlet hide it again.
- **Stay local.** Foldlet works offline without an account. It collects no analytics and does not record your screen.

## Install

1. [Download Foldlet.zip](https://github.com/YoyoLin008/Foldlet/releases/download/v2.1.0/Foldlet.zip) and double-click it to unzip.
2. Drag **Foldlet.app** into **Applications**. If you’re upgrading, quit the old copy before replacing it.
3. Open **Foldlet**. The app runs in the menu bar and has been tested on macOS 27.3.

The download is locally signed and hasn’t been notarized by Apple. If macOS blocks it, you can [build from source](#build-from-source).

## First launch

Foldlet follows your Mac’s language by default. Use the **globe menu** next to Quit to choose **System**, **English**, or **简体中文**. The change takes effect immediately and Foldlet remembers your choice.

| 1. Select the settings file | 2. Choose your apps |
| --- | --- |
| <img src="docs/images/setup.png" width="388" alt="First launch window with the blue file selection button below the Control Center filename"> | <img src="docs/images/settings.png" width="388" alt="Settings with five switches on, including Paste and Outlook, and two off, including Chrome"> |
| Click **Choose Settings File…**. Select `group.com.apple.controlcenter.plist` so Foldlet can read and update icon visibility. | Turn **on** the switch under **Hide** to move an app into the drawer. In this example, Paste goes into the drawer and Chrome stays in the menu bar. |

If the file picker opens elsewhere, press <kbd>Shift</kbd> + <kbd>Command</kbd> + <kbd>G</kbd>, paste this path, and press Return.

```text
~/Library/Group Containers/group.com.apple.controlcenter/Library/Preferences/group.com.apple.controlcenter.plist
```

Close the settings window and click the **arrow** in the menu bar. It points down when the drawer is open. Each selected app gets one spot in the drawer while it’s running, even if it has several menu bar icons.

<details>
<summary>See the same settings in Simplified Chinese and Dark Mode</summary>

<p align="center">
  <img src="docs/images/settings-zh.png" width="390" alt="Foldlet in Dark Mode with Simplified Chinese selected in the language menu">
</p>

</details>

## Using the drawer

| Action | Result |
| --- | --- |
| Click the arrow or press <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>M</kbd> | Open or close the drawer. |
| Click an icon | Open the app. For a menu bar utility, show its original icon for 15 seconds. |
| Right-click an icon | Open the app, reveal its icon temporarily, or move it back to the menu bar. |
| Click the gear or right-click the arrow | Open Foldlet settings. |
| Press <kbd>Esc</kbd> or click outside | Close the drawer. |

**Want to open an app’s menu directly?** Click **Accessibility…** in Foldlet settings. If you grant access, Foldlet tries to open the original menu when you click an icon. Support varies by app. Option-click to open the app instead.

Use the yellow button to minimize settings or the red button to close them. Foldlet keeps running in the menu bar. Right-click the arrow to bring settings back.

## Common questions

<details>
<summary><strong>How do I start Foldlet when I log in?</strong></summary>

Go to **System Settings → General → Login Items & Extensions**. Under **Open at Login**, click **+** and choose **Foldlet** from Applications.

</details>

<details>
<summary><strong>Why can’t I find Wi-Fi, Sound, or other system icons?</strong></summary>

Foldlet manages third-party apps. Use **System Settings → Menu Bar** for Apple’s built-in controls.

</details>

<details>
<summary><strong>How do I restore my icons or uninstall Foldlet?</strong></summary>

Right-click the arrow and click **Quit** in the upper-right corner. Foldlet restores the icons and remembers your choices for next time. To uninstall, quit first, then move **Foldlet.app** to the Trash.

Foldlet uses an internal Control Center preferences file that can change with macOS updates. If an icon stays hidden after a forced quit or update, turn it back on under **System Settings → Menu Bar → Menu Bar Controls**. Avoid changing the same icon in both places at once.

</details>

## Build from source

With Xcode Command Line Tools installed, run the following in Terminal.

```sh
git clone https://github.com/YoyoLin008/Foldlet.git
cd Foldlet
./build.sh
```

The script runs the preference and drawer layout tests and creates `Foldlet.zip` in the repository root. Your installed copy stays untouched.

<details>
<summary>Development and UI tests</summary>

Foldlet creates its settings window on demand and reuses visible table cells. Opening the drawer only looks up selected apps. There is no background polling.

To test language switching, appearance changes, scrolling, search, minimize and restore, run the following from the repository root in a logged-in Mac session. The test opens a temporary window with sample data and leaves your menu bar preferences untouched.

```sh
test_dir=$(mktemp -d)
xcrun clang -fobjc-arc -O2 -framework Cocoa -framework Carbon ui_test.m -o "$test_dir/ui_test"
"$test_dir/ui_test"
```

</details>
