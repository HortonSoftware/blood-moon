# Source this: `. scripts/env.sh`. It changes this shell only.
# Our own copy of the compiler and our own caches, shared by all worktrees of this repo.
REMOTE_TOOLS="${REMOTE_TOOLS:-$HOME/projects/blood-remote-tools}"
export REMOTE_TOOLS
export PATH="$REMOTE_TOOLS/mac/v0.0.28:$PATH"
export BLOOD_CC=/usr/bin/clang            # a Homebrew LLVM for Intel breaks the build otherwise
export BLOOD_TOOLCHAIN_AUTO=0             # never download another compiler
export BLOOD_PKG_CACHE="$REMOTE_TOOLS/cache/pkgs"
mkdir -p "$BLOOD_PKG_CACHE"
