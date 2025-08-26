#!/bin/bash

# Ganti path ini sesuai lokasi SDK kamu
ANDROID_SDK="$HOME/Android/Sdk"

# Versi NDK yang ingin di-install
NDK_VERSION="27.0.12077973"

# Jalankan sdkmanager untuk install/update NDK
"$ANDROID_SDK/cmdline-tools/latest/bin/sdkmanager" --install "ndk;$NDK_VERSION"

# Update local.properties agar Flutter tahu path NDK
LOCAL_PROPERTIES_FILE="android/local.properties"
if [ -f "$LOCAL_PROPERTIES_FILE" ]; then
    echo "ndk.dir=$ANDROID_SDK/ndk/$NDK_VERSION" >> "$LOCAL_PROPERTIES_FILE"
else
    echo "sdk.dir=$ANDROID_SDK" > "$LOCAL_PROPERTIES_FILE"
    echo "ndk.dir=$ANDROID_SDK/ndk/$NDK_VERSION" >> "$LOCAL_PROPERTIES_FILE"
fi

echo "✅ NDK versi $NDK_VERSION berhasil di-install dan diset."