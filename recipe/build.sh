#!/bin/bash
set -ex

gpu_args=()
if [[ "$target_platform" == linux-64 || "$target_platform" == linux-aarch64 ]]; then
    # Use the host compiler, not the MPI wrapper, for CUDA sources.
    export NVCC_CCBIN="$CXX"
    gpu_args+=(--with-cuda="$PREFIX")
fi
if [[ "$target_platform" == linux-64 ]]; then
    export ROCM_PATH="$PREFIX"
    gpu_args+=(--with-hip --with-hip-architectures=gfx908,gfx90a,gfx942,gfx950,gfx1030,gfx1100,gfx1101,gfx1200,gfx1201)
fi

if [[ ! -z "$mpi" && "$mpi" != "nompi" ]]; then
    export CC="${PREFIX}/bin/mpicc"
    export CXX="${PREFIX}/bin/mpic++"
    export WITH_MPI="--with-mpi"
else
    export WITH_MPI=""
fi

# Fix compatibility with python 3.12
# https://github.com/NanoComp/meep/pull/3028
sed -i.bak "s|import distutils\.sysconfig; print *(distutils\.sysconfig\.get_python_inc())|import sysconfig; print(sysconfig.get_path('include'))|" configure

./configure --prefix="${PREFIX}" --with-libctl=no --disable-static ${WITH_MPI} "${gpu_args[@]}" || { cat config.log; exit 1; }

make -j ${CPU_COUNT}

if [[ "${CONDA_BUILD_CROSS_COMPILATION:-}" != "1" || "${CROSSCOMPILING_EMULATOR}" != "" ]]; then
    # Only run tests if we are natively compiling or if we have an emulator
    # for example osx-arm64 cannot be emulated on osx-x86_64bit
    pushd tests
    OPENBLAS_NUM_THREADS=1 make -j ${CPU_COUNT} check
    popd
fi
make install
