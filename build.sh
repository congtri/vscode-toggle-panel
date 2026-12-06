#!/usr/bin/env bash
#
# build.sh — Build and optionally install the Toggle Panel extension.
#
# Usage:
#   ./build.sh                  # install deps if needed, typecheck, build
#   ./build.sh --package        # build + create a .vsix file
#   ./build.sh --install        # build + create a .vsix + install into VS Code
#   ./build.sh --clean --install
#
# Environment:
#   VSCODE_CLI=/path/to/code    # override the VS Code CLI used for --install
#   VSCODE_PROFILE=MyMac        # install into a specific VS Code profile
#
# Options:
#   -p, --package       Build and package a .vsix file
#   -i, --install       Build, package and install into VS Code (implies --package)
#   -c, --clean         Remove dist and old .vsix files before building
#       --profile NAME  Install into a VS Code profile (e.g. --profile MyMac)
#       --skip-typecheck
#   -h, --help

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

PACKAGE=0
INSTALL_EXTENSION=0
CLEAN=0
SKIP_TYPECHECK=0
PROFILE="${VSCODE_PROFILE:-}"

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  RESET=$'\033[0m'
  BOLD=$'\033[1m'
  GREEN=$'\033[32m'
  YELLOW=$'\033[33m'
  RED=$'\033[31m'
else
  RESET=""
  BOLD=""
  GREEN=""
  YELLOW=""
  RED=""
fi

info() { printf '%s==>%s %s\n' "$BOLD" "$RESET" "$*"; }
ok() { printf '%s✔%s %s\n' "$GREEN" "$RESET" "$*"; }
warn() { printf '%s!%s %s\n' "$YELLOW" "$RESET" "$*"; }
fail() {
  printf '%s✖%s %s\n' "$RED" "$RESET" "$*" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Usage: ./build.sh [options]

  (no options)        Install dependencies if needed, typecheck, build
  -p, --package       Build and package a .vsix file
  -i, --install       Build, package and install into VS Code (implies --package)
  -c, --clean         Remove dist and old .vsix files before building
      --profile NAME  Install into a VS Code profile (e.g. --profile MyMac)
      --skip-typecheck Skip the TypeScript check
  -h, --help          Show this help

Environment:
  VSCODE_CLI          Path to the VS Code CLI to use for --install
                      (defaults to `code` or the standard macOS app path)
  VSCODE_PROFILE      VS Code profile to install into (same as --profile)

Examples:
  ./build.sh                  # build for F5
  ./build.sh --package        # build + create VSIX
  ./build.sh --install        # build + create VSIX + install into VS Code
  ./build.sh --install --profile MyMac
  ./build.sh --clean -i       # clean, build, package and install
EOF
}

while (($# > 0)); do
  case "$1" in
    -p | --package)
      PACKAGE=1
      ;;
    -i | --install)
      INSTALL_EXTENSION=1
      PACKAGE=1
      ;;
    -c | --clean)
      CLEAN=1
      ;;
    --profile)
      [[ $# -ge 2 && -n "$2" ]] || fail "Missing value for --profile"
      PROFILE="$2"
      shift
      ;;
    --profile=*)
      PROFILE="${1#*=}"
      [[ -n "$PROFILE" ]] || fail "Missing value for --profile"
      ;;
    --skip-typecheck)
      SKIP_TYPECHECK=1
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf 'Invalid option: %s\n\n' "$1" >&2
      usage
      exit 1
      ;;
  esac
  shift
done

START_SECONDS=$SECONDS

command -v node >/dev/null 2>&1 || fail "Node.js not found. Install it from https://nodejs.org (>= 20 recommended)."
command -v npm >/dev/null 2>&1 || fail "npm not found."

NODE_MAJOR="$(node -p "Number(process.versions.node.split('.')[0])")"
if ((NODE_MAJOR < 20)); then
  fail "Current Node.js is $(node -v); version >= 20 is required."
fi

NAME="$(node -p "require('./package.json').name")"
VERSION="$(node -p "require('./package.json').version")"
VSIX=""

find_code_cli() {
  if [[ -n "${VSCODE_CLI:-}" ]]; then
    [[ -x "$VSCODE_CLI" ]] || fail "VSCODE_CLI is not executable: $VSCODE_CLI"
    printf '%s\n' "$VSCODE_CLI"
    return 0
  fi

  local candidate
  for candidate in \
    "$(command -v code 2>/dev/null || true)" \
    "$(command -v code-insiders 2>/dev/null || true)" \
    "/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code" \
    "/Applications/Visual Studio Code - Insiders.app/Contents/Resources/app/bin/code" \
    "$HOME/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code" \
    "/usr/share/code/bin/code" \
    "/snap/bin/code"; do
    if [[ -n "$candidate" && -x "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done

  return 1
}

info "Toggle Panel — build"
printf '    Directory : %s\n' "$ROOT_DIR"
printf '    Node      : %s\n' "$(node -v)"
printf '    npm       : %s\n\n' "$(npm -v)"

if ((CLEAN)); then
  info "Cleaning..."
  rm -rf "$ROOT_DIR/dist"
  rm -f "$ROOT_DIR"/*.vsix
  ok "Removed dist and old .vsix files"
fi

if [[ ! -d "$ROOT_DIR/node_modules" ]]; then
  info "Installing dependencies (first run)..."
  if [[ -f "$ROOT_DIR/package-lock.json" ]]; then
    npm ci --no-audit --no-fund
  else
    npm install --no-audit --no-fund
  fi
  ok "Dependencies installed"
elif [[ ! -f "$ROOT_DIR/node_modules/.package-lock.json" || "$ROOT_DIR/package.json" -nt "$ROOT_DIR/node_modules/.package-lock.json" ]]; then
  info "package.json changed — updating dependencies..."
  npm install --no-audit --no-fund
  ok "Dependencies updated"
else
  ok "Dependencies are up to date"
fi

if ((SKIP_TYPECHECK == 0)); then
  info "Checking TypeScript..."
  npm run typecheck
  ok "TypeScript is valid"
fi

if ((PACKAGE == 0)); then
  info "Building extension..."
  npm run build
  ok "Build complete: dist/extension.js"
fi

if ((PACKAGE == 1)); then
  VSCE="$ROOT_DIR/node_modules/.bin/vsce"
  [[ -x "$VSCE" ]] || fail "vsce not found. Run: npm install"

  VSIX="$ROOT_DIR/${NAME}-${VERSION}.vsix"
  info "Packaging VSIX (vsce runs 'vscode:prepublish' to build first)..."
  "$VSCE" package --no-dependencies --allow-missing-repository --out "$VSIX"
  ok "VSIX: $VSIX"
fi

if ((INSTALL_EXTENSION == 1)); then
  CODE_CLI="$(find_code_cli)" || fail "The 'code' command was not found. In VS Code run: Shell Command: Install 'code' command in PATH."
  [[ -n "$VSIX" && -f "$VSIX" ]] || fail "No VSIX file to install."

  info "Installing into VS Code..."
  printf '    CLI       : %s\n' "$CODE_CLI"
  if [[ -n "$PROFILE" ]]; then
    printf '    Profile   : %s\n' "$PROFILE"
    "$CODE_CLI" --profile "$PROFILE" --install-extension "$VSIX" --force
  else
    "$CODE_CLI" --install-extension "$VSIX" --force
  fi
  ok "Installed. Run 'Developer: Reload Window' in VS Code to load the extension."
fi

ELAPSED=$((SECONDS - START_SECONDS))
printf '\n%s✔ Build finished in %ss%s\n' "$BOLD$GREEN" "$ELAPSED" "$RESET"
printf '  Extension : %s\n' "$ROOT_DIR/dist/extension.js"
if [[ -f "$VSIX" ]]; then
  printf '  VSIX      : %s\n' "$VSIX"
fi
if [[ -n "$PROFILE" ]]; then
  printf '  Profile   : %s\n' "$PROFILE"
fi
printf '\nOpen the project in VS Code and press F5 to run the extension.\n'
