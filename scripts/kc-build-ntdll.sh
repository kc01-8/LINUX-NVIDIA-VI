#!/bin/bash
# Builds Wine's ntdll.so (the Unix side of ntdll) by itself, to put in a copy of Proton: the way Wine's
# makedep builds a Unix library, with the install paths Proton Experimental's own ntdll.so was built with,
# so that it finds the rest of that Proton the same way.
#
# usage: kc-build-ntdll.sh WINE_SOURCE CONFIG_DIR OUT_DIR
#   WINE_SOURCE  a checkout of Valve's Wine at the Proton's commit, with its generated headers made
#                (perl tools/make_requests; perl tools/make_specfiles)
#   CONFIG_DIR   a folder where that Wine's configure ran (its include/config.h is used; Makefile creation
#                may fail, config.h is enough): ../wine/configure --enable-win64 --without-x
#                --without-freetype --without-mingw --without-unwind
#   OUT_DIR      where the objects and ntdll.so go
#
# Check the result against the Proton's own: `nm -D --defined-only` must list the same symbols and
# `readelf -d` the same NEEDED libraries (libgcc_s.so.1, libc.so.6). Then copy the whole Proton folder and
# replace files/lib/wine/x86_64-unix/ntdll.so in the copy; Steam's own copy stays as it is.
set -euo pipefail
[[ $# -eq 3 ]] || { sed -n '5,13p' "$0" >&2; exit 2; }
src=$(realpath "$1"); cfg=$(realpath "$2")/include; out=$(realpath -m "$3")
[[ -f $cfg/config.h ]] || { echo "no $cfg/config.h" >&2; exit 1; }
[[ -f $src/dlls/ntdll/ntsyscalls.h ]] || { echo "run perl tools/make_specfiles in $src first" >&2; exit 1; }
mkdir -p "$out/unix"
# Proton's build prefix (strings in its ntdll.so) and build name.
prefix=/builds/proton/proton/build-dir/dst-wine-x86_64
printf 'const char wine_build[] = "wine-11.0";\n' > "$out/unix/version.c"
flags=(-m64 -I"$out" -I"$src/dlls/ntdll" -I"$cfg" -I"$src/include" -D__WINESRC__ -D_NTSYSTEM_ -D_ACRTIMP=
       -DWINBASEAPI= -DWINE_UNIX_LIB -fPIC -fasynchronous-unwind-tables -Wall -pipe -fcf-protection=none
       -fvisibility=hidden -fno-stack-protector -fno-strict-aliasing -gdwarf-4 -g -O2)
objs=()
cd "$src/dlls/ntdll"
for c in $(sed -n '/^SOURCES = /,/^$/p' Makefile.in | grep -oE 'unix/[a-z0-9_]+\.c'); do
    o=$out/${c%.c}.o
    extra=()
    if [[ $c == unix/loader.c ]]; then
        extra=(-DBINDIR="\"$prefix/bin\"" -DLIBDIR="\"$prefix/lib\"" -DDATADIR="\"$prefix/share\"" -DSYSTEMDLLPATH='""')
    fi
    gcc -c -o "$o" "$c" "${flags[@]}" "${extra[@]}"
    objs+=("$o")
done
gcc -c -o "$out/unix/version.o" "$out/unix/version.c" "${flags[@]}"
objs+=("$out/unix/version.o")
gcc -o "$out/ntdll.so" -shared -Wl,-Bsymbolic -Wl,-soname,ntdll.so -Wl,-z,defs "${objs[@]}"
echo "built $out/ntdll.so"
