#!/bin/bash
echo "===== SETTING UP INITIAL WORKSPACE ====="
export WORK_SPACE=$(realpath .)

if [[ -e $WORK_SPACE/source ]]; then
    rm -rf $WORK_SPACE/source
fi
mkdir -p $WORK_SPACE/source

if [[ -e $WORK_SPACE/install ]]; then
    rm -rf $WORK_SPACE/install
fi
mkdir -p $WORK_SPACE/install

cd $WORK_SPACE/source
git clone https://github.com/Lurgypai/enc_wrapper.git
git clone https://github.com/mercury-hpc/mercury --recursive
git clone https://github.com/Lurgypai/pdc.git

export ENCWRAPPER_SRC_DIR=$WORK_SPACE/source/enc_wrapper
export MERCURY_SRC_DIR=$WORK_SPACE/source/mercury
export PDC_SRC_DIR=$WORK_SPACE/source/pdc

export ENCWRAPPER_DIR=$WORK_SPACE/install/enc_wrapper
export MERCURY_DIR=$WORK_SPACE/install/mercury
export PDC_DIR=$WORK_SPACE/install/pdc

mkdir -p $ENCWRAPPER_SRC_DIR
mkdir -p $MERCURY_SRC_DIR
mkdir -p $PDC_SRC_DIR

mkdir -p $ENCWRAPPER_DIR
mkdir -p $MERCURY_DIR
mkdir -p $PDC_DIR

export PDC_PROJECT=m2621

# Save the environment variables to a file
echo "export WORK_SPACE=$WORK_SPACE" > $WORK_SPACE/pdc_env.sh
echo "export MERCURY_SRC_DIR=$MERCURY_SRC_DIR" >> $WORK_SPACE/pdc_env.sh
echo "export ENCWRAPPER_SRC_DIR=$ENCWRAPPER_SRC_DIR" >> $WORK_SPACE/pdc_env.sh
echo "export PDC_SRC_DIR=$PDC_SRC_DIR" >> $WORK_SPACE/pdc_env.sh
echo "export MERCURY_DIR=$MERCURY_DIR" >> $WORK_SPACE/pdc_env.sh
echo "export ENCWRAPPER_DIR=$ENCWRAPPER_DIR" >> $WORK_SPACE/pdc_env.sh
echo "export PDC_DIR=$PDC_DIR" >> $WORK_SPACE/pdc_env.sh

# echo "export HG_TRANSPORT=sockets" >> $WORK_SPACE/pdc_env.sh
# echo "export HG_HOST=lo" >> $WORK_SPACE/pdc_env.sh

echo "===== SETTING UP LIBFABRIC ====="

module unload libfabric
module laod libfabric/2.3.1

echo "module unload libfabric" >> $WORK_SPACE/pdc_env.sh
echo "module load libfabric/2.3.1" >> $WORK_SPACE/pdc_env.sh

echo "$LD_LIBRARY_PATH"

echo "===== SETTING UP MERCURY ====="
cd $MERCURY_SRC_DIR

# Checkout a release version
git checkout v2.2.0
mkdir build
cd build
cmake -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
    -DCMAKE_C_COMPILER=cc -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$MERCURY_DIR" -DBUILD_SHARED_LIBS=ON \
    -DBUILD_TESTING=OFF -DMERCURY_USE_BOOST_PP=ON -DMERCURY_USE_CHECKSUMS=OFF \
    -DNA_USE_OFI=ON -DNA_USE_SM=OFF \
    ..
make -j && make install

# Test the installation
ctest

# Set the environment variables
export LD_LIBRARY_PATH="$MERCURY_DIR/lib:$LD_LIBRARY_PATH"
export PATH="$MERCURY_DIR/include:$MERCURY_DIR/lib:$PATH"
echo 'export LD_LIBRARY_PATH=$MERCURY_DIR/lib:$LD_LIBRARY_PATH' >> $WORK_SPACE/pdc_env.sh
echo 'export PATH=$MERCURY_DIR/include:$MERCURY_DIR/lib:$PATH' >> $WORK_SPACE/pdc_env.sh

echo "===== SETTING UP GCRYPT ====="
$WORK_SPACE/get_gcrypt.sh
export GPGERROR_SRC_DIR=$WORK_SPACE/source/gpgerror
export GCRYPT_SRC_DIR=$WORK_SPACE/source/gcrypt
export GPGERROR_DIR=$WORK_SPACE/install/gpgerror
export GCRYPT_DIR=$WORK_SPACE/install/gcrypt

echo "export GPGERROR_SRC_DIR=$GPGERROR_SRC_DIR" >> $WORK_SPACE/pdc_env.sh
echo "export GCRYPT_SRC_DIR=$GCRYPT_SRC_DIR" >> $WORK_SPACE/pdc_env.sh
echo "export GPGERROR_DIR=$GPGERROR_DIR" >> $WORK_SPACE/pdc_env.sh
echo "export GCRYPT_DIR=$GCRYPT_DIR" >> $WORK_SPACE/pdc_env.sh

export LD_LIBRARY_PATH="$GPGERROR_DIR/lib:$GCRYPT_DIR/lib:$LD_LIBRARY_PATH"
export PATH="$GPGERROR_DIR/include:$GPGERROR_DIR/bin:$GCRYPT_DIR/include:$GCRYPT_DIR/bin:$PATH"

echo 'export LD_LIBRARY_PATH="$GPGERROR_DIR/lib:$GCRYPT_DIR/lib:$LD_LIBRARY_PATH"' >> $WORK_SPACE/pdc_env.sh
echo 'export PATH="$GPGERROR_DIR/include:$GPGERROR_DIR/bin:$GCRYPT_DIR/include:$GCRYPT_DIR/bin:$PATH"' >> $WORK_SPACE/pdc_env.sh

echo "===== SETTING UP ENC_WRAPPER ====="
$WORK_SPACE/get_enc_wrapper.sh
export ENCWRAPPER_SRC_DIR=$WORK_SPACE/source/enc_wrapper
export ENCWRAPPER_DIR=$WORK_SPACE/install/enc_wrapper

echo 'export ENCWRAPPER_SRC_DIR=$WORK_SPACE/source/enc_wrapper' >> $WORK_SPACE/pdc_env.sh
echo 'export ENCWRAPPER_DIR=$WORK_SPACE/install/enc_wrapper' >> $WORK_SPACE/pdc_env.sh

export LD_LIBRARY_PATH="$ENCWRAPPER_DIR/lib:$LD_LIBRARY_PATH"
export PATH="$ENCWRAPPER_DIR/include:$PATH"

echo 'export LD_LIBRARY_PATH="$ENCWRAPPER_DIR/lib:$LD_LIBRARY_PATH"' >> $WORK_SPACE/pdc_env.sh
echo 'export PATH="$ENCWRAPPER_DIR/include:$PATH"' >> $WORK_SPACE/pdc_env.sh

echo "===== SETTING UP PDC ====="
cd $PDC_SRC_DIR
git checkout add-more-encryption

cd $WORK_SPACE
./compile_pdc.sh

export LD_LIBRARY_PATH="$PDC_DIR/lib:$LD_LIBRARY_PATH"
export PATH="$PDC_DIR/include:$PDC_DIR/lib:$PATH"
echo 'export LD_LIBRARY_PATH=$PDC_DIR/lib:$LD_LIBRARY_PATH' >> $WORK_SPACE/pdc_env.sh
echo 'export PATH=$PDC_DIR/include:$PDC_DIR/lib:$PATH' >> $WORK_SPACE/pdc_env.sh
