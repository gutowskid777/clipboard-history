# Clipboard History

A clipboard history for macOS that lives in your menu bar. Everything you copy is saved. Press **⌃⌥V** (Control + Option + V) to search it and paste any of it back.

No account, no network, no Xcode needed to build. About 900 lines of Swift.

![The history panel, opened with ⌃⌥V (sample data)](docs/screenshot.png)

## The shortcut

**⌃⌥V opens the history.** That is the default.

It is not ⌘⇧V on purpose: most apps already use ⌘⇧V for "paste without formatting". You can change it in Settings to ⌘⇧V, ⌥⌘V, ⌃⌘V, Hyper V (⌃⌥⇧⌘V), or turn it off and open the history from the menu bar icon.

Inside the history:

| Key | What it does |
|---|---|
| type | search everything you copied (text, links, file names, the app it came from) |
| ↑ ↓ | move through the list |
| ⏎ | paste the item into the app you were just in |
| ⌘⏎ | copy it without pasting |
| ⌘1 to ⌘9 | paste one of the first nine items |
| ⌘P | pin or unpin (pinned items stay at the top and are never trimmed) |
| ⌘⌫ | delete the item |
| ⎋ | clear the search, or close |

Double-click an item to paste it.

## What it keeps

- Text, links, images, and files copied in Finder
- The app each item was copied from, and when
- The last 300 items by default (100, 300 or 1,000 in Settings), plus everything pinned
- Copying the same thing again moves it to the top instead of making a duplicate

It never saves copies from password managers (1Password, Bitwarden, LastPass, Dashlane, Keychain Access, Apple Passwords) or anything an app marks as concealed or temporary.

History is stored only on your Mac in `~/Library/Application Support/Clipboard History/`, readable only by your user account. The app has no network code.

## Install

1. Download `Clipboard-History.zip` from [Releases](../../releases) and unzip it.
2. Drag **Clipboard History.app** into Applications.
3. The app is not notarized by Apple, so macOS blocks it the first time. Run this once in Terminal:
   ```
   xattr -dr com.apple.quarantine "/Applications/Clipboard History.app"
   ```
4. Open it. A clipboard icon appears in the menu bar and Settings opens.
5. For ⏎ to paste straight into your app, click **Allow Accessibility** in Settings and switch it on. Without it, ⏎ copies the item and you press ⌘V yourself.

Turn on **Open at login** in Settings so it is always running.

## Build from source

Needs macOS 14 or later and the Xcode command-line tools (`xcode-select --install`). Full Xcode is not needed.

```
git clone https://github.com/gutowskid777/clipboard-history.git
cd clipboard-history
scripts/build.sh            # builds build/Clipboard History.app (Apple silicon + Intel)
scripts/build.sh --install  # also copies it to /Applications and opens it
```

Builds are signed ad hoc, so macOS asks for Accessibility again after each rebuild. To keep the permission, create a code-signing certificate in Keychain Access and run `SIGN_IDENTITY="Your Cert Name" scripts/build.sh`.

## How it works

| File | Job |
|---|---|
| `Sources/ClipboardHistory.swift` | Checks the clipboard twice a second, saves new items, skips password managers, trims to the limit, puts an item back on the clipboard |
| `Sources/ClipboardView.swift` | The floating search panel. It never takes focus from your app, so ⏎ can hand focus back and send ⌘V |
| `Sources/HotKey.swift` | The global shortcut, through Carbon's `RegisterEventHotKey` (no permission needed) |
| `Sources/main.swift` | Menu bar icon, Settings window, open at login |
| `Sources/Settings.swift` | Saved preferences |

## Background

I first built this as the clipboard feature of [Armada](https://github.com/strombolini/Armada), an AI search app for macOS, and it was merged into that project ([PR #1](https://github.com/strombolini/Armada/pull/1)). This is the same feature as its own small app, for anyone who wants clipboard history without the rest. If you used it inside Armada, your history is copied over the first time this app opens. If you run both, set one of them to a different shortcut.

## License

MIT
