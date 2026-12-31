# Source this in the repo, from bash or zsh: `. scripts/settings.sh`. It reads local.env (see local.env.example) of this
# checkout, or else of the main checkout that this worktree belongs to. A variable already in the environment wins.
settings_file="$(git rev-parse --show-toplevel)/local.env"
[ -f "$settings_file" ] || settings_file="$(cd "$(git rev-parse --git-common-dir)/.." && pwd)/local.env"
if [ -f "$settings_file" ]; then
  while IFS='=' read -r settings_name settings_value || [ -n "$settings_name" ]; do
    case "$settings_name" in
      PC|PC_ROOT|MAC_TOOLS|STUDY|NOTARY_PROFILE) printenv "$settings_name" >/dev/null || export "$settings_name=$settings_value" ;;
      ''|'#'*) ;;
      *) echo "local.env: unknown setting $settings_name" >&2 ;;
    esac
  done < "$settings_file"
fi
unset settings_file settings_name settings_value
if [ -z "${PC:-}" ] || [ -z "${PC_ROOT:-}" ] || [ -z "${MAC_TOOLS:-}" ]; then
  echo "PC, PC_ROOT or MAC_TOOLS is missing: copy local.env.example to local.env and fill it in" >&2
  return 1
fi
# The PC's folder as cmd wants it, and as scp wants it.
PC_DIR=$(printf %s "$PC_ROOT" | tr / '\\')
PC_SCP=$(printf %s "$PC_ROOT" | tr '\\' /)
# This branch's copy on the PC: PC_DIR\src\PC_NAME.
PC_NAME=$(git branch --show-current | tr / -)
