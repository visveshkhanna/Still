<div align="center">

<img src="apps/docs/public/mark.svg" alt="" width="72" height="72">

# Still

**An animated do-not-disturb screen for macOS.**

[![CI](https://github.com/visveshkhanna/Still/actions/workflows/ci.yml/badge.svg)](https://github.com/visveshkhanna/Still/actions/workflows/ci.yml)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-242428)
![Swift](https://img.shields.io/badge/Swift-SwiftUI-e6532c)

[Website](https://still.visvesh.dev) · [Build](#build) · [Scenes](#story-reel) · [User guide](https://still.visvesh.dev/docs/) · [Deploy the website](apps/docs/README.md)

</div>

![Still’s Story Reel showing five animated plushies and the do-not-disturb message](.github/assets/reel.jpg)

Still covers every connected display with a short, silent story while your background work continues. Start it from the menu bar or press **Control + Option + S**. When you return, click anywhere on the screen to solve a shuffled number sequence, enter a phrase, or do both.

> **Privacy:** Still is a courtesy sign. It can be bypassed. Use the macOS Lock Screen when you need to secure your Mac.

## Build

Use Xcode 26 or later with the macOS 26 SDK. The deployment target is macOS 13. The build script creates an ad hoc signed app for your Mac. There is no prebuilt installer in this repository.

```sh
git clone git@github.com:visveshkhanna/Still.git
cd Still
./build.sh
open dist/Still.app
```

You can move the app to Applications. Closing Settings leaves the menu bar item active.

## Using Still

<img align="right" width="310" src=".github/assets/settings.jpg" alt="Still settings showing the scene preview, start shortcut and unlock options">

**Start manually.** Choose Start in Settings or the Still menu, or change the global shortcut. The key picker uses physical US keyboard positions.

**Choose a scene.** Loop one title, play Story Reel, or shuffle all 12 individual scenes with Random. Each plays once per round. The last scene of one round never starts the next. All displays share the playback clock.

**Keep the lid open.** Still requests that macOS prevent idle display and system sleep while active. Manual sleep, system locks and managed policies can still apply. Work that needs keyboard or pointer focus may be interrupted.

**Touch ID (optional).** Enable Allow fingerprint unlock in Settings. Click anywhere on the overlay or press Return to request a scan. Cancel to enter your Still phrase or complete the sequence. A successful scan skips both the phrase and sequence. Still uses macOS LocalAuthentication and never receives fingerprint data.

**Return at any time.** Select 1 through 6 in order. A mistake resets the sequence. To add a phrase, enter it twice and save it. Disable the sequence to use the phrase alone.

Use a unique phrase. Still stores a salted PBKDF2 digest locally. If you forget it, Force Quit Still, reopen Settings and remove the phrase.

<br clear="all">

## Screenshots

| Midnight Drive | Production Is Down |
| --- | --- |
| ![Two plushies in a mint convertible](.github/assets/drive.jpg) | ![Putting out a laptop fire](.github/assets/outage.jpg) |
| **Grand Theft Plush** | **Alien Abduction** |
| ![A plush car jumping a cone](.github/assets/chase.jpg) | ![A flying saucer lifting the triangle](.github/assets/alien.jpg) |

## Story Reel

Choose **Story Reel** for a four-second cast introduction followed by ten silent 16-second stories, starting with Alien Abduction, or select any title to loop that story. The full reel takes 2 minutes 44 seconds. The heist loot and the pizza getaway direction change on alternate passes. Reduce Motion holds a representative frame.

| Story | Action |
| --- | --- |
| Grand Theft Plush | A red convertible jumps traffic cones while a patrol car gives chase. |
| Production Is Down | An emergency response team puts out a laptop fire and discovers a pizza oven. |
| The Heist | A masked crew cracks a vault for a snack. |
| Fight Club | Two boxers dodge punches and compete for the championship belt. |
| Alien Abduction | A flying saucer tries to lift a plushie and gets pulled down instead. |
| The Bug Hunt | One ladybug turns into a swarm that chases the hunter. |
| Portal Problems | The cast tumbles through two fabric portals. |
| Agent Swarm | One agent delegates to five, who each recruit five more. |
| The Last Pizza Slice | A tiny chef steals the slice while everyone else dives for it. |
| Midnight Drive | Two friends cruise past palm trees under a felt moon. |

The 27 original plush props are packaged in three transparent sprite sheets. Scenes run locally using SwiftUI Canvas.

## Motion and credits

Plush Brawl is a looping shootout: the five plushies take cover behind stitched sandbags and trade fire with felt blasters, with dodges, knockouts, a mega blaster and friendly fire. In Showdown, two plushies duel while the others peek over a pillow wall and cheer. The blasters, pellets and fluff bursts are drawn in code. The headline lifts one word at a time every eight seconds. Enable Reduce Motion in macOS Accessibility settings for still versions.

The WebP sprites and eye animation timings come from OpenBot by Synthetify Labs. The motion was adapted to SwiftUI from `packages/ui/src/styles/primitives.css`. The previous fishing video and portraits are kept in ArchivedArtwork outside the app. See [OpenBot license](ThirdParty/OpenBot/LICENSE) and [notice](ThirdParty/OpenBot/NOTICE) for the PolyForm Noncommercial terms. Both files are included in the app.


## Development

| Path | Contents |
| --- | --- |
| [Sources/Still](Sources/Still) | SwiftUI, AppKit, keyboard shortcuts, playback and artwork |
| [Sources/StillCore](Sources/StillCore) | Themes and unlock sequence logic |
| [Tests](Tests/StillCoreTests) | Timing, rendering, phrase and sequence checks |
| [apps/docs](apps/docs) | Landing page, guide and Cloudflare Worker configuration |
| [scripts](scripts) | Screenshot capture from native views |
| [ThirdParty](ThirdParty) | Bundled license and notices |
| [ArchivedArtwork](ArchivedArtwork) | Earlier artwork excluded from the app bundle |

```sh
swift test
STILL_LIVE_TEST=1 swift test
./scripts/screenshots.sh
```

See [Contributing](CONTRIBUTING.md) for local checks, [Security](SECURITY.md) for reporting, and [the deployment guide](apps/docs/README.md) for connecting Cloudflare Workers Builds.
