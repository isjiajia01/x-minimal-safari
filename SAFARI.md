# x–minimal for Safari

A macOS Safari port of [x–minimal](https://github.com/os6/x-minimal) by Cody Collier.
All of the design and nearly all of the code is his; this rewrite only changes how
the extension is packaged for Safari, plus the notes below.

x–minimal is licensed under the GPL-3.0. This port keeps that licence and the
original copyright. The name "x–minimal" and its logo are the original author's and
are not part of the licence; if you publish your own version, give it its own name.

## Build

Needs macOS, Xcode (with command line tools), and [Bun](https://bun.sh).

```sh
bun install
./scripts/safari.sh             # build the Safari bundle into .output/safari-mv3
./scripts/safari.sh --xcode     # also generate the Xcode project in safari-xcode/
./scripts/safari.sh --sign      # build, generate, and sign a Release app in build/
```

Override the defaults with environment variables:

```sh
APP_NAME=QuietX BUNDLE_ID=com.example.quietx TEAM=ABCDE12345 ./scripts/safari.sh --sign
```

`--sign` uses your `Apple Development` certificate and needs a team. If `TEAM` is
unset the script reads the team from that certificate, which works for a typical
single-account setup. The app is signed but not notarised; Safari loads it from
`/Applications` without "Allow Unsigned Extensions", but you cannot redistribute
it that way without a Developer ID and notarisation.

## Install

```sh
ditto build/Build/Products/Release/XMinimal.app /Applications/XMinimal.app
open /Applications/XMinimal.app
```

Then in Safari:

1. Settings → Extensions → tick **XMinimal**
2. On the same page, set website access for **x.com** to **Allow**. Safari does not
   run content scripts until website access is granted, even with the extension on.

`⌥⇧R` (or the toolbar button) turns the styles off and on, which is the quickest
way to tell an x–minimal bug from a plain X bug.

## What the port had to change

- **Packaging.** Apple's `safari-web-extension-packager` wraps the extension in a
  macOS app. The container app and its `.appex` are generated from
  `.output/safari-mv3`, so the Xcode project is a build artifact: edit `entrypoints/`
  and `wxt.config.ts`, then regenerate.
- **Bundle identifiers.** The packager names the container app after `--app-name`
  and the extension after a lowercased bundle id. With a mixed-case app name those
  two disagree, and Xcode stops with "embedded binary's bundle identifier is not
  prefixed with the parent app's bundle identifier". `scripts/safari.sh` lowers the
  container id after generating the project. If you regenerate the project by hand,
  you have to do the same.
- **Nothing else.** No source change was needed: the manifest uses `storage` and
  content scripts only, and Safari has supported the `world: "MAIN"` content-script
  key since Safari 18. The packager still prints
  `Warning: the following keys … not supported: world`; that warning predates the
  support and the key is kept in the Safari build. Not yet confirmed on a page: see
  *What is not verified* below.

## Performance

The upstream claim is that x–minimal scrolls like stock X. That holds for script and
layout, but not for style recalculation, in both Chrome and Safari on this machine:

Measured with the project's own `tests/perf.ts` (40-step scripted scroll, median of
two rounds, signed in, headless Chromium 156, macOS, Apple silicon). Times are main
thread milliseconds.

| page | metric | off | on | on ÷ off |
|---|---|---|---|---|
| home | style | 178 | 1173 | ×6.6 |
| home | main-thread task | 1978 | 2624 | ×1.33 |
| status | style | 26 | 257 | ×9.8 |
| status | main-thread task | 548 | 780 | ×1.42 |
| profile | style | 197 | 2001 | ×10.2 |
| profile | main-thread task | 2332 | 4045 | ×1.73 |
| search | style | 175 | 1507 | ×8.6 |
| search | main-thread task | 2187 | 3165 | ×1.45 |

There is no Safari number here: Playwright has no Safari driver that can hold a
signed-in session, so the table is Chromium. The Safari build runs the same files,
so the two should track closely, but that is an expectation, not a measurement.

In practice: the main thread does 1.3–1.7× the work, style recalc is where all of it
goes, and slow frames per scroll go from a handful to roughly 15–25. Scrolling does
not feel stuck, but this is not free, and it is not the "few percent" the upstream
README describes.

## What is not verified

- **Main-world stamping in Safari.** The stylesheet is written against attributes
  (`data-rxt-*`) that `stamp.content.ts` writes from the page's own world. Safari 18
  and later accept `world: "MAIN"`, but whether the stamp actually attaches on a
  live x.com page under Safari's content-security policy has not been checked. If
  styling looks partial or the page restyles late, start here.
- **X Chat and X Calls.** Both are mounted in shadow roots. An extension's CSS can
  reach into a shadow root only some ways; open Chat and Calls once and compare with
  Chrome.
- **Site access.** Safari grants website access per site and per extension; until
  that is granted nothing runs and the extension looks broken.

## Uninstall

```sh
rm -rf /Applications/XMinimal.app
```

Safari drops the extension from its settings the next time it starts. To remove the
build products as well: `rm -rf build safari-xcode .output .output-e2e`.
