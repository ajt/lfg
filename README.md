# LFG

A macOS menu bar app that does one thing: tells you when a pull request is waiting on your review.

LFG stands for "let's fucking go".

## What it does

- Shows **LFG** in the menu bar, with a red count of the reviews waiting on you.
- Sends a notification, with sound, for each new review request. Clicking it opens the pull request.
- Click the menu bar item for the list, newest pull request first. Click a row to open it in your browser.
- A pull request disappears once you approve it or request changes, or when it is merged or closed.
- Right-click a pull request to **Ignore** it. Ignored pull requests leave the count and never alert. The "ignored" link in the footer brings them back.
- Right-click the menu bar item for Refresh, Open on GitHub and Quit.

It checks GitHub every 60 seconds, and again when your Mac wakes.

## Install

Download `LFG-<version>.dmg` from the [latest release](https://github.com/ajt/lfg/releases/latest), open it, and drag LFG to Applications.

The app is signed with a Developer ID and notarized by Apple, so it opens without any Gatekeeper workaround.

LFG needs macOS 15 or later and runs on both Apple silicon and Intel Macs.

## Connect GitHub

LFG looks for a token in this order:

1. A personal access token you paste into **Settings** (the ⋯ menu in the popover). It is stored in your login keychain. A classic token needs the `repo` scope.
2. The token from the [GitHub CLI](https://cli.github.com), if you have run `gh auth login`. There is nothing to set up in this case.

Only github.com is supported.

## Notifications

macOS asks for permission the first time LFG runs. If you miss the prompt or decline it, LFG shows "Notifications are off" in the popover footer and plays a sound instead of showing an alert. Turn alerts on in System Settings → Notifications → LFG.

## Settings

- **Include requests to my teams**: on by default. Turn it off to see only requests made to you by name.
- **Play a sound for new requests**
- **Sound**: the macOS default, any sound installed on your Mac, or your own file. **Add…** takes an AIFF, WAV or CAF file up to 30 seconds long. The sound you choose is copied to `~/Library/Sounds` as `LFG Alert - <name>`, which is where macOS looks for it.
- **Launch at login**: install LFG in Applications before turning this on.

## Build from source

You need Xcode 16 or later. There are no dependencies.

| Command | What it does |
| --- | --- |
| `make app` | Builds `build/LFG.app` |
| `make run` | Builds and launches it |
| `make install` | Builds, copies it to `/Applications` and launches it |
| `make test` | Runs the unit tests |
| `make dmg` | Builds the signed disk image at `build/LFG-<version>.dmg` |

`make app` signs with the first Apple Development identity in your keychain and falls back to ad-hoc signing. Set `CODESIGN_IDENTITY` to choose a different one.

`make dmg` needs a Developer ID Application identity. Release builds are also notarized. Store your Apple credentials once, then pass the profile name:

```sh
xcrun notarytool store-credentials lfg --apple-id <apple-id> --team-id <team-id>
NOTARY_PROFILE=lfg make dmg
```

## How it works

The source is a Swift package in `Sources/LFG`:

| Folder | Contents |
| --- | --- |
| `App` | Entry point and app delegate |
| `MenuBar` | The menu bar item, its wordmark and badge, and the popover |
| `GitHub` | The GraphQL client and token lookup |
| `Store` | Polling, the ignore list, and the logic that decides what is new |
| `Notifications` | System notifications and the fallback sound |
| `Views` | The SwiftUI popover |

Each poll runs one GraphQL search for open pull requests with `review-requested:@me`. GitHub clears a review request when you submit a review, which is why reviewed pull requests drop off the list.
