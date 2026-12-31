# The website of Blood Moon

Blood Moon is a remote desktop app, written in [Blood](https://blood-lang.org/), being made so that you can use your own computers from any of
them. It is not out yet. This repo is its page, not the app.

Unofficial. Not connected with Anomaly, the makers of Blood.

## The picture

The page opens on the Moon, with the shadow of the Earth going over it until all of it is red, and then drawing back a little. The name lies across it: black where it is on the Moon, red
where it reaches past the rim. A pointer moves the shadow, from an almost white moon to a whole eclipse and out at the other side.

It is drawn at 30 pictures a second while something moves, and not at all otherwise. The opening takes under five seconds. With reduced
motion, without JavaScript or without WebAssembly the page shows a still of it, and all words are in the HTML.

## How it is made

All of it is written in Blood 0.0.28:

- `moon/` works out the near side of the Moon from where its seas and craters are, and the shadow on it
- `press/` draws the pictures that do not move: the name, the code, the number pad, the screens, the rim at the foot, the small moons, the card for shared links
- `site/` is the part that moves, as WebAssembly. Its style sheet, fonts and loader are in `site/files/`
- `start/` has the words (`start/page.blood`) and builds everything into `docs/`, for GitHub Pages

The JavaScript in `site/files/js/` is [blood-web](https://github.com/anomalyco/blood-web)'s own loader, unchanged. Its `blood-motion.min.js`
is left out: the loader asks for that only when a page moves its elements, which this one does not.

## Build

Needs Blood 0.0.28 and `wasm-ld`, which comes with LLVM's linker (`brew install lld` on a Mac). From the root of the repo:

```sh
blood run start.main             # writes all of docs/; with -- --dev it is faster and page.wasm larger
blood run start.art.main         # only the pictures
python3 -m http.server --bind 127.0.0.1 -d docs   # any web server will do; then open http://localhost:8000
```

Edit `moon/`, `press/`, `site/` and `start/`, not `docs/`, and commit `docs/` with them. If a build says `dlopen refused .../libLLVM.dylib`,
put `BLOOD_CC=/usr/bin/clang` before the command.

Before a commit:

```sh
blood check
blood lint
blood test
```

The section "Where it stands" has a date. Change both together, in `start/page.blood`.

## Licence

MIT. blood-web and Blood (MIT), OpenMono and Anton (SIL Open Font License): see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
