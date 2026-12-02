#!/bin/bash

# -msimd128: SIMDe then uses WebAssembly SIMD, which makes alignment several times faster
make -f Makefile.simde CC=$CC AR=$AR CFLAGS="-O2 -msimd128 -Wno-pass-failed -Wno-return-type $WASI_CFLAGS" LIBS="-lm -lz $WASI_LDFLAGS" minimap2
cp minimap2 ../wasi/build/minimap2.wasm
