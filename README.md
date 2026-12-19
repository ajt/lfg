# LFG

A macOS menu bar app that does one thing: tells you when a pull request is waiting on your review.

LFG stands for "let's fucking go".

## What it does

- Shows **LFG** in the menu bar, with a red count of the reviews waiting on you.
- Sends a notification, with sound, for each new review request. Clicking it opens the pull request.
- Click the menu bar item for the list, newest pull request first. Click a row to open it in your browser.
- A pull request disappears once you approve it or request changes, or when it is merged or closed.
- Right-click a pull request to **Ignore** it. Ignored pull requests leave the count and never alert. The "ignored" link in the footer brings them back.
- Right-click the menu bar item for Refresh, Open on GitHub, Check for Updates and Quit.
- Updates itself: LFG looks for a new version about once a day and offers to install it.

It checks GitHub every 60 seconds, and again when your Mac wakes.

## Install

Download `LFG-<version>.dmg` from the [latest release](https://github.com/ajt/lfg/releases/latest), open it, and drag LFG to Applications.

The app is signed with a Developer ID and notarized by Apple, so it opens without any Gatekeeper workaround.

LFG needs macOS 15 or later and runs on both Apple silicon and Intel Macs.

## Updates

From version 1.3.0, LFG checks this repository's releases about once a day and offers to install any newer version. Right-click the menu bar item and choose **Check for Updates…** to check straight away, or turn the daily check off in Settings.

Updates are handled by [Sparkle](https://sparkle-project.org). The update feed and each installer are verified against a signing key built into the app before anything is installed. When a background check finds a new version, LFG doesn't interrupt you: an **Update to …** link appears in the popover footer and in the right-click menu. Versions before 1.3.0 don't update themselves; install 1.3.0 or later by hand once.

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
- **Check for updates automatically**: on by default.

## Build from source

You need Xcode 16 or later. The only dependency is [Sparkle](https://sparkle-project.org), which Swift Package Manager fetches on the first build.

| Command | What it does |
| --- | --- |
| `make app` | Builds `build/LFG.app` |
| `make run` | Builds and launches it |
| `make install` | Builds, copies it to `/Applications` and launches it |
| `make test` | Runs the unit tests |
| `make dmg` | Builds the signed disk image at `build/LFG-<version>.dmg` and the update feed at `build/appcast.xml` |

`make app` signs with the first Apple Development identity in your keychain and falls back to ad-hoc signing. Set `CODESIGN_IDENTITY` to choose a different one.

`make dmg` needs a Developer ID Application identity. Release builds are also notarized. Store your Apple credentials once, then pass the profile name:

```sh
xcrun notarytool store-credentials lfg --apple-id <apple-id> --team-id <team-id>
NOTARY_PROFILE=lfg make dmg
```

### Publishing a release

Raise both version numbers in `Support/Info.plist` (Sparkle compares `CFBundleVersion`), run `make dmg`, then upload the disk image and the feed to a release tagged `v<version>`:

```sh
gh release create v<version> build/LFG-<version>.dmg build/appcast.xml
```

Installed copies read `appcast.xml` from whichever release is marked latest, so a release without the feed attached breaks update checks until the next one.

The feed and the installer are signed with a Sparkle key held in your login keychain. `make dmg` fails if it can't find one. To publish from your own fork, create a key with `.build/artifacts/sparkle/Sparkle/bin/generate_keys`, then put the public key it prints in `SUPublicEDKey` and your own feed address in `SUFeedURL`, both in `Support/Info.plist`, and run `make dmg` with `REPO_URL` set to your repository's address.

## How it works

The source is a Swift package in `Sources/LFG`:

| Folder | Contents |
| --- | --- |
| `App` | Entry point and app delegate |
| `MenuBar` | The menu bar item, its wordmark and badge, and the popover |
| `GitHub` | The GraphQL client and token lookup |
| `Store` | Polling, the ignore list, and the logic that decides what is new |
| `Notifications` | System notifications and the fallback sound |
| `Updates` | The Sparkle updater |
| `Views` | The SwiftUI popover |

Each poll runs one GraphQL search for open pull requests with `review-requested:@me`. GitHub clears a review request when you submit a review, which is why reviewed pull requests drop off the list.
