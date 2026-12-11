# Build environment for the Android 4.1 (Droid 4) APK. See build-droid4.sh.
{ pkgs ? import <nixpkgs> {
    config = { allowUnfree = true; android_sdk.accept_license = true; };
  }
}:
let
  android = pkgs.androidenv.composeAndroidPackages {
    platformVersions = [ "36" ];
    buildToolsVersions = [ "36.0.0" ];
    cmakeVersions = [ "3.22.1" ];
    includeNDK = true;
    ndkVersions = [ "23.2.8568313" ];
  };
  sdk = "${android.androidsdk}/libexec/android-sdk";
in
pkgs.mkShell {
  nativeBuildInputs = with pkgs; [
    android.androidsdk jdk21 git gnumake cmake pkg-config
    wget unzip zip bzip2 xz file perl python3 gettext
    gcc_multi # LuaJIT needs a 32-bit host compiler
  ];
  ANDROID_HOME = sdk;
  ANDROID_NDK = "${sdk}/ndk/23.2.8568313";
  JAVA_HOME = "${pkgs.jdk21}";
  # the aapt2 that Gradle downloads does not run on NixOS
  GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${sdk}/build-tools/36.0.0/aapt2";
}
