<div align="center">
  <img src="Assets/AppIcon.png" alt="" width="112">
  <h1>MyMacNeverSleeps</h1>
  <p><strong>Close the lid. Keep things running.</strong></p>
</div>

MyMacNeverSleeps is a free macOS app that keeps your MacBook awake with the lid closed, even without an external display. Use it to finish a download, build or render while you step away.

## Install

You need a MacBook with Apple silicon and macOS 14 or later. Closed-lid behavior can vary by model and macOS version.

1. Download the arm64 ZIP from [GitHub Releases](https://github.com/VladislavDegtyarenko/MyMacNeverSleeps/releases/latest).
2. Unzip it and move the app to Applications. The original 1.1 release still uses the name **KeepMyMacAwake**.
3. Open the app and turn the ghost switch on. On first use, macOS asks for administrator approval to install a system service.

The app uses an ad hoc signature and has not been notarized by Apple. macOS may block the download from opening. You can also build from source.

## Keep your Mac awake

Click or drag the ghost switch in the main window or click the menu bar ghost to use the same controls. Closing the window keeps the app running. The menu bar ghost shows open eyes when active, pause bars when paused and closed eyes when off. Wait for the app to confirm that your Mac is awake before closing the lid.

On supported MacBooks, the built-in trackpad gives a short pulse when a click or tap changes the switch. During a drag, you feel one pulse the first time the switch passes halfway, even if you drag it back.

- In Settings, choose battery, power adapter or both. Switching to an excluded power source pauses the session. The switch stays on and the ghost rests with its eyes closed. Switching back resumes the session.
- On battery, the switch turns off at 20% by default. You can change this limit in Settings. After a low-battery stop, turn the switch on manually when ready.
- Turn the switch off or quit the app to restore normal sleep. Removing the app alone leaves the system service installed.

**Keep your Mac ventilated. Turn the switch off before putting it in a bag.**

In Settings, choose System, Dark or Light for the main window, menu bar panel and Settings. The app remembers your choice. System follows macOS by default.

## Updates

Version 1.1 needs one manual upgrade to a release with Sparkle. Quit the old app and install MyMacNeverSleeps in its place. Your power settings and the installed sleep service carry over.

In a release with Sparkle, open Settings to check for updates manually or enable daily checks. You choose when to install an update.

## Build from source

Install the Xcode Command Line Tools. The first build downloads Sparkle and verifies its checksum. Local builds omit update controls unless you supply the release public key in `SPARKLE_PUBLIC_KEY`. From the project folder, run:

```sh
sh test.sh
sh build.sh
open MyMacNeverSleeps.app
```

The SwiftUI app lives in `App/`. The helper in `Service/` manages the sleep setting. Both keep their original system identifiers so existing preferences and service installations survive the rename.
