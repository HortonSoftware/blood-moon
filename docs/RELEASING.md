# A release

`scripts/release.sh` makes the files on our own computers. It publishes nothing, and installs and opens nothing.

| File in `out/release` | What is so |
|---|---|
| `Blood-Moon-Mac.dmg` | Apple silicon only. Developer ID, hardened runtime, notarized; the app and the disk are both stapled |
| `Blood-Moon-Windows-Setup.exe` | Host, setup and licences in one file. Not signed |
| `SHA256SUMS.txt` | Both sums |

The names never change: the website links to `releases/latest/download/NAME`.

## Once

- A "Developer ID Application" certificate in the Mac's keychain.
- `NOTARY_PROFILE` in `local.env`: the name of a sign-in kept by `xcrun notarytool store-credentials`.
- The PC of `local.env`, set up as in [TOOLCHAIN.md](TOOLCHAIN.md).

## Each time

1. Put the version in `pkg/product/product.blood`, then the page's two mentions and its
   date in `website/start/page.blood`, and `docs/release-notes/VERSION.md`.
2. `scripts/check.sh`, `scripts/website.sh check`, `scripts/website.sh build`, on the PC `scripts\check.cmd`. Commit.
3. `scripts/release.sh`. It stops when Apple, Gatekeeper or the trial on the PC says no.
   Files that were removed from the repository since stay in the PC's copy, and the build can stumble over them: delete them there.
4. Tag, push, and `gh release create vVERSION out/release/* --notes-file docs/release-notes/VERSION.md`. Don't mark it as a
   pre-release: GitHub leaves those out of `latest`, and the website's links would lead nowhere.
   The tag has to be `v` and three numbers: older apps read it to find out that there is a new version.
5. `scripts/website.sh branch`, then push `gh-pages`. After the release, or the links are dead for a while.

## The website

GitHub Pages serves the root or `/docs` of a branch. `/docs` of `main` holds these texts, so the built page has a branch of its own:
`scripts/website.sh branch` makes `gh-pages` out of the committed `website/docs` and changes no file here. In the repository's settings,
Pages: branch `gh-pages`, folder `/ (root)`. The page then is at <https://hortonsoftware.github.io/blood-moon/>. On GitHub's free plan
that needs a public repository.

## Signing for Windows

Until the setup is signed, SmartScreen says "Windows protected your PC", and the question for administrator rights says "Unknown publisher". A
signature needs a certificate from a known authority. In `scripts/build-setup.cmd`, sign the host before it goes into the setup, and the
setup after its last change.
