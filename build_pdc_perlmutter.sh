#!/bin/bash
set -euo pipefail

echo "===== LOADING PERLMUTTER MODULES & ENVIRONMENT ====="
for m in PrgEnv-gnu cray-mpich cmake; do
    module load "$m" >/dev/null 2>&1 || echo "note: module load $m failed" >&2
done

pkg-config --exists libfabric || { echo "libfabric not found by pkg-config" >&2; exit 1; }

export WORK_SPACE=$(realpath .)
export MERCURY_REF=${MERCURY_REF:-v2.4.1}
export J=${J:-16}

cat << EOF > "$WORK_SPACE/pdc_env.sh"
for m in PrgEnv-gnu cray-mpich cmake; do
    module load "\$m" >/dev/null 2>&1 || true
done

export WORK_SPACE=$WORK_SPACE
export ENCWRAPPER_SRC_DIR=$WORK_SPACE/source/enc_wrapper
export MERCURY_SRC_DIR=$WORK_SPACE/source/mercury
export PDC_SRC_DIR=$WORK_SPACE/source/pdc
export GPGERROR_SRC_DIR=$WORK_SPACE/source/gpgerror
export GCRYPT_SRC_DIR=$WORK_SPACE/source/gcrypt

export ENCWRAPPER_DIR=$WORK_SPACE/install/enc_wrapper
export MERCURY_DIR=$WORK_SPACE/install/mercury
export PDC_DIR=$WORK_SPACE/install/pdc
export GPGERROR_DIR=$WORK_SPACE/install/gpgerror
export GCRYPT_DIR=$WORK_SPACE/install/gcrypt
export PDC_PROJECT=m2621

# Prepended in reverse priority order so PDC_DIR and MERCURY_DIR come first
for _d in "\$GPGERROR_DIR" "\$GCRYPT_DIR" "\$ENCWRAPPER_DIR" "\$MERCURY_DIR" "\$PDC_DIR"; do
    for _sub in lib lib64; do
        if [ -d "\$_d/\$_sub" ] && [[ ":\${LD_LIBRARY_PATH:-}:" != *":\$_d/\$_sub:"* ]]; then
            export LD_LIBRARY_PATH="\$_d/\$_sub\${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH}"
        fi
    done
    if [ -d "\$_d/bin" ] && [[ ":\${PATH:-}:" != *":\$_d/bin:"* ]]; then
        export PATH="\$_d/bin\${PATH:+:\$PATH}"
    fi
done
unset _d _sub

export CC=cc
export CXX=CC
export CRAYPE_LINK_TYPE=dynamic
export MPICH_MAX_THREAD_SAFETY=multiple
unset HG_HOST CUDA_ROOT_DIR
EOF

source "$WORK_SPACE/pdc_env.sh"

echo "===== SETTING UP INITIAL WORKSPACE ====="
rm -rf "$WORK_SPACE/source" "$WORK_SPACE/install"
mkdir -p "$WORK_SPACE/source" "$WORK_SPACE/install"

git clone https://github.com/Lurgypai/enc_wrapper.git "$ENCWRAPPER_SRC_DIR"
git clone --recurse-submodules https://github.com/mercury-hpc/mercury.git "$MERCURY_SRC_DIR"
git clone https://github.com/Lurgypai/pdc.git "$PDC_SRC_DIR"

echo "===== SETTING UP MERCURY ($MERCURY_REF) ====="
git -C "$MERCURY_SRC_DIR" fetch -q --tags
git -C "$MERCURY_SRC_DIR" checkout -q "$MERCURY_REF"
git -C "$MERCURY_SRC_DIR" submodule update -q --init --recursive

cmake -S "$MERCURY_SRC_DIR" -B "$MERCURY_SRC_DIR/build" \
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
    -DCMAKE_C_COMPILER=cc \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$MERCURY_DIR" \
    -DBUILD_SHARED_LIBS=ON \
    -DBUILD_TESTING=OFF \
    -DMERCURY_USE_BOOST_PP=ON \
    -DMERCURY_USE_CHECKSUMS=OFF \
    -DNA_USE_OFI=ON \
    -DNA_USE_SM=OFF

cmake --build "$MERCURY_SRC_DIR/build" -j"$J"
cmake --install "$MERCURY_SRC_DIR/build"

# Mercury stopped shipping mercury_list.h after 2.3; install the 2.3.1 copy for PDC
[ -e "$MERCURY_DIR/include/mercury_list.h" ] ||
    git -C "$MERCURY_SRC_DIR" show v2.3.1:src/util/mercury_list.h > "$MERCURY_DIR/include/mercury_list.h"

source "$WORK_SPACE/pdc_env.sh"

echo "===== SETTING UP GCRYPT & ENC_WRAPPER ====="
cd "$WORK_SPACE"
"$WORK_SPACE/get_gcrypt.sh"
source "$WORK_SPACE/pdc_env.sh"

"$WORK_SPACE/get_enc_wrapper.sh"
source "$WORK_SPACE/pdc_env.sh"

echo "===== SETTING UP PDC ====="
git -C "$PDC_SRC_DIR" checkout add-more-encryption
"$WORK_SPACE/compile_pdc.sh"
source "$WORK_SPACE/pdc_env.sh"
