#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}
avd=agame_api35
serial=emulator-5580
package=com.agorevski.onemorefloor
apk=build/OneMoreFloor.apk

adb_target() {
    "$sdk/platform-tools/adb" -s "$serial" "$@"
}

case ${1:-help} in
    build)
        godot=${GODOT:-godot}
        version=$("$godot" --version)
        [[ $version == 4.7.2.stable* ]] || { echo "Expected Godot 4.7.2, got $version" >&2; exit 1; }
        jdk=${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")}
        [[ -x $jdk/bin/keytool && -x $sdk/platform-tools/adb ]] || {
            echo "Set JAVA_HOME and ANDROID_HOME to your JDK and Android SDK." >&2
            exit 1
        }
        # Keep editor settings private to this checkout.
        export XDG_CONFIG_HOME="$PWD/build/.config"
        mkdir -p "$XDG_CONFIG_HOME/godot"
        cat > "$XDG_CONFIG_HOME/godot/editor_settings-4.7.tres" <<EOF
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$jdk"
export/android/android_sdk_path = "$sdk"
export/android/shutdown_adb_on_exit = false
EOF
        "$godot" --headless --import
        "$godot" --headless --export-debug Android "$PWD/$apk"
        ;;
    emulator|headless)
        flags=()
        [[ $1 == headless ]] && flags+=(-no-window)
        # ANGLE avoids SwiftShader's GLES fragment uniform limit on Godot canvas shaders.
        exec "$sdk/emulator/emulator" -avd "$avd" -port 5580 -no-snapshot -read-only -no-audio -gpu swangle "${flags[@]}"
        ;;
    run)
        [[ -f $apk ]] || { echo "Run $0 build first." >&2; exit 1; }
        for ((i=0; i<90; i++)); do
            if [[ $(adb_target shell getprop sys.boot_completed 2>/dev/null) == 1 ]]; then
                break
            fi
            sleep 2
        done
        if ((i == 90)) || [[ $(adb_target shell getprop ro.kernel.qemu) != 1 ]] ||
            ! adb_target emu avd name | tr -d '\r' | grep -Fxq "$avd"; then
            echo "Expected a booted $avd at $serial. Run $0 emulator first." >&2
            exit 1
        fi
        adb_target install --no-incremental -r "$apk"
        adb_target shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p "$package"
        sleep 10
        adb_target shell pidof "$package"
        ;;
    *)
        echo "Usage: $0 build | emulator | headless | run"
        echo "Start 'emulator' in a separate terminal; 'run' waits for boot and installs the debug build."
        ;;
esac
