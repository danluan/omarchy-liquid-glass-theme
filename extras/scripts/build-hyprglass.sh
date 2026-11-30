#!/usr/bin/env bash
# Build the hyprglass compositor plugin (real refraction for Liquid Glass) for
# the running Hyprland version and install it to
# ~/.local/share/liquid-glass/hyprglass.so, the path the settings panel and
# the theme's hyprland.lua use. Nothing is loaded here: turn refraction on in
# the Liquid Glass settings panel (Control Center > settings > Refraction).
#
#   build-hyprglass.sh [--quiet]
#
# Needs git, make, cmake and g++, plus Hyprland's headers (shipped by the
# hyprland package in /usr/include/hyprland). Never runs sudo.
set -euo pipefail

REPO="https://github.com/hyprnux/hyprglass.git"
BASE="$HOME/.local/share/liquid-glass"
SRC="$BASE/hyprglass-src"
OUT="$BASE/hyprglass.so"
QUIET=0
[[ ${1:-} == --quiet ]] && QUIET=1
say() { (( QUIET )) || printf '==> %s\n' "$*"; }
die() { printf 'build-hyprglass: %s\n' "$*" >&2; exit 1; }

for tool in git make cmake g++ hyprctl; do
  command -v "$tool" >/dev/null || die "missing $tool"
done
[[ -d /usr/include/hyprland ]] || die "Hyprland headers not found in /usr/include/hyprland"

# "Hyprland 0.56.2 built from branch ..." -> 0.56
version=$(hyprctl version 2>/dev/null | sed -n 's/^Hyprland \([0-9]*\.[0-9]*\)\.[0-9]*.*/\1/p' | head -n1)
[[ -n $version ]] || die "could not read the Hyprland version (is Hyprland running?)"
branch="hyprland-$version"

mkdir -p "$BASE"
if [[ -d $SRC/.git ]]; then
  say "Updating $SRC"
  git -C "$SRC" fetch --quiet origin
else
  say "Cloning hyprglass into $SRC"
  git clone --quiet "$REPO" "$SRC"
fi

git -C "$SRC" rev-parse --verify --quiet "origin/$branch" >/dev/null \
  || die "hyprglass has no branch $branch for Hyprland $version yet; keep the blur-only look until it does"
say "Building branch $branch"
git -C "$SRC" checkout --quiet -B "$branch" "origin/$branch"
make -C "$SRC" -j"$(nproc)" >"$BASE/build.log" 2>&1 || die "build failed, see $BASE/build.log"

so=$(find "$SRC" -maxdepth 2 -name 'hyprglass.so' -newer "$SRC/Makefile" -print -quit)
[[ -n $so ]] || so="$SRC/hyprglass.so"
[[ -f $so ]] || die "build produced no hyprglass.so, see $BASE/build.log"

# Atomic replace: a running Hyprland keeps its mapped copy until it restarts.
install -m 755 "$so" "$OUT.new" && mv -f "$OUT.new" "$OUT"
git -C "$SRC" rev-parse --short HEAD > "$BASE/hyprglass.commit"
echo "$version" > "$BASE/hyprglass.hyprland"
say "Installed $OUT ($branch @ $(cat "$BASE/hyprglass.commit"))"
