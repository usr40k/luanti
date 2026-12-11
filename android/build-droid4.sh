#!/usr/bin/env bash
# Builds the native dependencies for API 16, then the debug APK.
# Run from anywhere: nix-shell android/droid4-shell.nix --run 'bash android/build-droid4.sh'
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$here/droid4-deps
out=$here/native/deps/armeabi-v7a

[ -d "$work" ] || git clone https://github.com/luanti-org/luanti_android_deps "$work"
sed -i 's/^\(\s*\)API=21$/\1API=16/' "$work/build.sh"
grep -q 'API=16$' "$work/build.sh" || { echo "could not set API level in build.sh"; exit 1; }

# Gettext: bionic at API 16 lacks things the gettext command line tools need, and
# only libintl is used, so build just that. Without tsearch libintl uses its
# own list-based cache instead of calling a function that is not there.
sed -i 's/^\tmake$/\tmake -C intl/; s/--enable-static --disable-shared$/--enable-static --disable-shared ac_cv_func_tsearch=no/' "$work/scripts/Gettext.sh"

# libzip: its command line tools need fts, which Android 4.1 lacks
sed -i 's/-DBUILD_{EXAMPLES,OSSFUZZ,REGRESS}=OFF/-DBUILD_{TOOLS,EXAMPLES,OSSFUZZ,REGRESS,DOC}=OFF/' "$work/scripts/LibZip.sh"

# OpenAL Soft: newer releases need C++20 library features that NDK r23 lacks
sed -i 's/^ver=1\.25\.1$/ver=1.23.1/; s/-DALSOFT_NO_CONFIG_UTIL=TRUE/-DALSOFT_NO_CONFIG_UTIL=TRUE -DALSOFT_UTILS=FALSE -DALSOFT_EXAMPLES=FALSE/' "$work/scripts/OpenAL-Soft.sh"

# SQLite: its SQL math functions need log2(), which bionic only has from API 18
sed -i 's/--disable-fts{3,4,5} --disable-rtree$/--disable-fts{3,4,5} --disable-rtree --disable-math/' "$work/scripts/SQLite.sh"

# SQLite: only the library is needed, and its shell does not link without math
sed -i 's/^\tmake$/\tmake libsqlite3.a/; s/^\tmake_install_copy$/\tmkdir $pkgdir\/include\n\tcp libsqlite3.a $pkgdir\/\n\tcp $srcdir\/sqlite-autoconf\/sqlite3.h $srcdir\/sqlite-autoconf\/sqlite3ext.h $pkgdir\/include\//' "$work/scripts/SQLite.sh"

cd "$work"
for script in scripts/*.sh; do
	name=$(basename "$script" .sh)
	[ -e "done-$name" ] && continue
	bash -e build.sh "$name" armeabi-v7a
	touch "done-$name"
done

# Only copied once everything built: Gradle skips its API 21 download if this exists
rm -rf "$out"
mkdir -p "$out"
cp -a deps/armeabi-v7a/. "$out/"

cd "$here"
./gradlew assembleDebug
find "$here/app/build/outputs/apk" -name '*.apk'
