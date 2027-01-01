# Source this in the repo: `. scripts/env.sh`. It changes this shell only.
# Our own copy of the compiler and our own caches, shared by all worktrees of this repo.
. "$(git rev-parse --show-toplevel)/scripts/settings.sh" || return 1
export PATH="$MAC_TOOLS/mac/v0.0.30:$PATH"
export BLOOD_CC=/usr/bin/clang            # a Homebrew LLVM for Intel breaks the build otherwise
export BLOOD_TOOLCHAIN_AUTO=0             # never download another compiler
export BLOOD_PKG_CACHE="$MAC_TOOLS/cache/pkgs"
mkdir -p "$BLOOD_PKG_CACHE"
