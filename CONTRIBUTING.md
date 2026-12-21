# Contributing to Still

Build on macOS with Xcode 26 or newer. Keep scene timing independent of the screen refresh rate. Test Reduce Motion, Reduce Transparency and the Settings preview when changing rendering.

1. Run `swift test` and `./build.sh`. Set `STILL_LIVE_TEST=1` for a real-time shuffle transition.
2. For visual changes, run `./scripts/screenshots.sh`. Inspect the six images in [.github/assets](.github/assets) before committing them.
3. Try starting from the menu, Settings and the shortcut on a test desktop. Check app switching, multiple displays, both unlock methods and sleep prevention. Verify that exiting removes every overlay.
4. For site changes, run `npm ci` and `npm run check` in [apps/docs](apps/docs). Check narrow and wide layouts and keyboard navigation with `npm run preview`.

Use a focused commit for each independent change. Include the relevant checks and screenshots in your pull request. Document the source and usage terms of new artwork. See [NOTICE](NOTICE) for the current third-party terms.
