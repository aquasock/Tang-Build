#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
#
# Shared toolchain paths.  Source this file; do not run it.
#
#   . scripts/env.sh
#
# Every toolchain lives in this repository's own `toolchain/` directory, not in
# a home directory, so that builds run from the synced tree and a checkout moved
# anywhere still finds its tools.  `toolchain/` is gitignored: it holds
# oss-cad-suite, the Gowin IDE, the nextpnr builds and the cross toolchains,
# which are large and machine-local.  TOOLCHAIN.md says what belongs there.
#
# Override any single path with its own variable, or move the whole set with
# TANG_TOOLS.  Nothing here defaults into /tmp: that cost this project a
# bitstream to a reboot.

tang_build_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TANG_TOOLS=${TANG_TOOLS:-$tang_build_root/toolchain}

OSS_CAD_SUITE=${OSS_CAD_SUITE:-$TANG_TOOLS/oss-cad-suite}
NEXTPNR_BUILD=${NEXTPNR_BUILD:-$TANG_TOOLS/nextpnr-mathieufro}
APICULA_FORK=${APICULA_FORK:-$(dirname "$tang_build_root")/apicula-mathieufro}
GOWINHOME=${GOWINHOME:-$TANG_TOOLS/gowin-1.9.11.03}
PYDEPS=${PYDEPS:-$TANG_TOOLS/pydeps}
PY=${PY:-$OSS_CAD_SUITE/py3bin/python3}

# Build outputs go under the repository's gitignored build/, never into the
# toolchain directory.
TANG_BUILD_OUT=${TANG_BUILD_OUT:-$tang_build_root/build}

export TANG_TOOLS OSS_CAD_SUITE NEXTPNR_BUILD APICULA_FORK GOWINHOME PYDEPS PY TANG_BUILD_OUT

# nextpnr's embedded interpreter was built with prefix /yosyshq and aborts
# without PYTHONHOME (TOOLCHAIN.md, "The embedded interpreter").
export PYTHONHOME=${PYTHONHOME:-$OSS_CAD_SUITE}

_tang_missing=0
for _p in "$NEXTPNR_BUILD/nextpnr-himbaechel" "$OSS_CAD_SUITE/environment" "$PYDEPS"; do
    [[ -e $_p ]] || { echo "env.sh: missing $_p" >&2; _tang_missing=1; }
done
unset _p
[[ $_tang_missing == 0 ]] || {
    echo "env.sh: the toolchains are not in $TANG_TOOLS; see TOOLCHAIN.md" >&2
    return 1 2>/dev/null || exit 1
}
unset _tang_missing
