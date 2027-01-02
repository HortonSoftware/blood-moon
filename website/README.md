# The website of Blood Moon

Blood Moon is a remote desktop app, written in [Blood](https://blood-lang.org/): see your Windows PC or your Mac on another computer, and use it from there. This folder is its page; the app is in the rest of the repo. The folder is a workspace of its own, and its `docs/` has
nothing to do with the `docs/` of the app.

Unofficial. Not connected with Anomaly, the makers of Blood.

## The picture

The page opens on the Moon, with the shadow of the Earth going over it until all of it is red, and then drawing back a little. The name lies across it: black where it is on the Moon, red
where it reaches past the rim. A pointer moves the shadow, from an almost white moon to a whole eclipse and out at the other side.

It is drawn at 30 pictures a second while something moves, and not at all otherwise. The opening takes under five seconds. With reduced
motion, without JavaScript or without WebAssembly the page shows a still of it, and all words are in the HTML.

## How it is made

All of it is written in Blood 0.0.30:

- `moon/` works out the near side of the Moon from where its seas and craters are, and the shadow on it
- `press/` draws the pictures that do not move: the name, the code, the number pad, the screens, the rim at the foot, the small moons, the card for shared links
- `site/` is the part that moves, as WebAssembly. Its style sheet, fonts and loader are in `site/files/`
- `start/` has the words (`start/page.blood`) and builds everything into `docs/`, for a host of plain files such as GitHub Pages

The JavaScript in `site/files/js/` is [blood-web](https://github.com/anomalyco/blood-web)'s own loader, unchanged. Its `blood-motion.min.js`
and `blood-host.min.js` are left out: the loader asks for the one only when a page moves its elements, and for the other when a page
uses more of the browser, such as passkeys or files. This page does neither.

## Build

Needs Blood 0.0.30 and `wasm-ld`, which comes with LLVM's linker (`brew install lld` on a Mac). From this folder, after `. ../scripts/env.sh`:

```sh
blood run start.main             # writes all of docs/; with -- --dev it is faster and page.wasm larger
blood run start.art.main         # only the pictures
python3 -m http.server --bind 127.0.0.1 -d docs   # any web server will do; then open http://localhost:8000
```

Edit `moon/`, `press/`, `site/` and `start/`, not `docs/`, and commit `docs/` with them. If a build says `dlopen refused .../libLLVM.dylib`,
put `BLOOD_CC=/usr/bin/clang` before the command.

The build compiles `page.wasm` without SIMD by itself: with it, Blood 0.0.30 gets some loops over small whole numbers wrong in WebAssembly
([issue 4424](https://github.com/anomalyco/blood/issues/4424)).

Before it writes `index.html` the build checks the page: every file it names is there, links within it lead somewhere, every picture has
its words and its size, nothing is in it that its own policy would block, and `page.wasm` has not grown past a limit (`WASM_MOST` in
`start/main.blood`). If something is wrong it says what, fails, and leaves the old `index.html`.

Before a commit:

```sh
blood check
blood lint
blood test
```

The section "Where it stands" has a date. Change both together, in `start/page.blood`.

How it gets online: [docs/RELEASING.md](../docs/RELEASING.md).

`../scripts/website.sh check` and `../scripts/website.sh build` do these from anywhere.

## Licence

MIT, for this folder. blood-web and Blood (MIT), OpenMono and Anton (SIL Open Font License): see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
