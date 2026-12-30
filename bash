# build_apk_local.sh  (run from project root, Ubuntu/Debian)
set -euo pipefail

V=4.3-stable
G=/tmp/godot_$V
S=$HOME/asdk
KS=$HOME/debug.keystore

sudo apt-get update -qq
sudo apt-get install -y apksigner zipalign adb openjdk-17-jdk-headless unzip wget

B=https://github.com/godotengine/godot/releases/download/$V
[ -x "$G" ] || { wget -q $B/Godot_v${V}_linux.x86_64.zip -O /tmp/g.zip && unzip -q -o /tmp/g.zip -d /tmp && mv /tmp/Godot_v${V}_linux.x86_64 "$G"; }
T=$HOME/.local/share/godot/export_templates/${V/-/.}
if [ ! -d "$T" ]; then
  wget -q $B/Godot_v${V}_export_templates.tpz -O /tmp/t.tpz
  unzip -q -o /tmp/t.tpz 'templates/android*' 'templates/version.txt' -d /tmp/t
  mkdir -p "$(dirname "$T")" && mv /tmp/t/templates "$T"
fi

mkdir -p $S/platform-tools $S/build-tools/34.0.0 $S/cmdline-tools/latest/bin
ln -sf "$(which adb)" $S/platform-tools/adb
ln -sf "$(which apksigner)" $S/build-tools/34.0.0/apksigner
ln -sf "$(which zipalign)" $S/build-tools/34.0.0/zipalign
printf '#!/bin/sh\nexit 0\n' > $S/cmdline-tools/latest/bin/sdkmanager
chmod +x $S/cmdline-tools/latest/bin/sdkmanager

[ -f "$KS" ] || keytool -keyalg RSA -genkeypair -alias androiddebugkey -keypass android \
  -keystore "$KS" -storepass android -dname "CN=Android Debug,O=Android,C=US" \
  -validity 9999 -deststoretype pkcs12

mkdir -p ~/.config/godot
cat > ~/.config/godot/editor_settings-4.tres <<EOT
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$S"
export/android/java_sdk_path = "$(dirname "$(dirname "$(readlink -f "$(which keytool)")")")"
EOT

export GODOT_ANDROID_KEYSTORE_DEBUG_PATH=$KS
export GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android

mkdir -p build
"$G" --headless --path . --import || true
"$G" --headless --path . --export-debug "Android Debug" build/white444-debug.apk
echo "Done: build/white444-debug.apk"
