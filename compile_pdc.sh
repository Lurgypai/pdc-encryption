#!/bin/bash
set -euo pipefail

export CC=cc
export CXX=CC
export CRAYPE_LINK_TYPE=dynamic
export ENCWRAPPER_ROOT_DIR="$ENCWRAPPER_DIR"
unset CUDA_ROOT_DIR

mercury_args() {
    local m=$1 lib=$1/lib
    [ -e "$lib/libmercury.so" ] || lib=$1/lib64
    [ -e "$lib/libmercury.so" ] || { echo "ERROR: libmercury.so not found under $m" >&2; exit 1; }
    echo "-DMERCURY_DIR=$m/share/cmake/mercury" \
         "-DCMAKE_PREFIX_PATH=$m" \
         "-DMERCURY_INCLUDE_DIR=$m/include" \
         "-DMERCURY_LIBRARY=$lib/libmercury.so" \
         "-DMERCURY_NA_LIBRARY=$lib/libna.so" \
         "-DMERCURY_UTIL_LIBRARY=$lib/libmercury_util.so"
}

rm -rf "$PDC_SRC_DIR/build"
mkdir -p "$PDC_SRC_DIR/build"
cd "$PDC_SRC_DIR/build"

# shellcheck disable=SC2046
cmake -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
    -DCMAKE_BUILD_TYPE="${BUILD_TYPE:-Release}" \
    -DCMAKE_C_COMPILER=cc \
    -DCMAKE_INSTALL_PREFIX="$PDC_DIR" \
    -DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
    -DBUILD_SHARED_LIBS=ON \
    -DBUILD_TESTING=ON \
    -DBUILD_MPI_TESTING=ON \
    -DPDC_ENABLE_MPI=ON \
    -DPDC_ENABLE_LUSTRE=ON \
    -DPDC_SERVER_CACHE=ON \
    -DCUDA_ENABLED=OFF \
    -DMPI_RUN_CMD=srun \
    $(mercury_args "$MERCURY_DIR") \
    ..

grep -q "^MERCURY_DIR:[A-Z]*=$MERCURY_DIR/" CMakeCache.txt || {
    echo "ERROR: PDC configured against wrong Mercury: $(grep '^MERCURY_DIR:' CMakeCache.txt)" >&2
    exit 1
}

BEAR=$(command -v bear || true)
${BEAR:+"$BEAR" --} cmake --build . -j"${J:-16}"
cmake --install .

[ -e compile_commands.json ] && mv -f compile_commands.json "$PDC_SRC_DIR/"
