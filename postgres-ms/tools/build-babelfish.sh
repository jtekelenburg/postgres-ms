#!/usr/bin/env bash
# Build the locked upstream compatibility profile, not the root PG20 tree.
set -euo pipefail
if [[ $# != 1 || ${1:-} == --help ]]; then
    echo "Usage: $0 /absolute/empty/install-prefix"
    echo "Requires the pinned sources, native build dependencies, and ANTLR 4.13.2 runtime."
    [[ ${1:-} == --help ]] && exit 0
    exit 2
fi
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
prefix=$1
case "$prefix" in
    /*) ;;
    *) echo "Use an absolute installation prefix" >&2; exit 2;;
esac
if [[ "$prefix" == / || ( -e "$prefix" && ! -d "$prefix" ) ]]; then
    echo "Invalid installation prefix" >&2
    exit 2
fi
if [[ -d "$prefix" && -n "$(ls -A -- "$prefix")" ]]; then
    echo "Refusing to overwrite a nonempty installation prefix" >&2
    exit 2
fi
jobs=${JOBS:-4}
[[ "$jobs" =~ ^[1-9][0-9]*$ ]] || { echo "JOBS must be a positive integer" >&2; exit 2; }
python3 "$root/tools/source_profile.py" verify
engine="$root/upstream/babelfish-engine"
extensions="$root/upstream/babelfish-extensions"
for cmd in make gcc g++ bison flex cmake java pkg-config; do
    command -v "$cmd" >/dev/null || { echo "Missing prerequisite: $cmd" >&2; exit 1; }
done
mkdir -p -- "$prefix"
(
    cd "$engine"
    ./configure --prefix="$prefix" --with-openssl --with-gssapi \
        --with-libxml --with-uuid=ossp --with-icu
    make -j "$jobs"
    make install
    make -C contrib -j "$jobs"
    make -C contrib install
)
export PG_CONFIG="$prefix/bin/pg_config"
export PG_SRC="$engine"
export PATH="$prefix/bin:$PATH"
# Upstream makefiles locate the ANTLR C++ runtime according to their
# own CMake configuration. Install it as described in contrib/README.md.
for module in babelfishpg_money babelfishpg_common babelfishpg_tds babelfishpg_tsql; do
    make -C "$extensions/contrib/$module" -j "$jobs"
    make -C "$extensions/contrib/$module" install
done
echo "Build complete. Initialize a separate PG18 data directory with TLS and restrictive hba rules."
