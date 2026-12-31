#!/bin/zsh
set -euo pipefail
umask 022
TASK_ROOT="${0:A:h:h}"
TASK_VERSION="${1:-1.1.0}"
TASK_BUILD_NUMBER="${2:-6}"
if [[ ! "$TASK_VERSION" =~ '^[0-9]+\.[0-9]+\.[0-9]+$' || ! "$TASK_BUILD_NUMBER" =~ '^[0-9]+$' ]]; then
    print -u2 "版本应为 x.y.z，构建号应为非负整数。"
    exit 1
fi
cd "$TASK_ROOT"
swift build -c release
TASK_BIN="$(swift build -c release --show-bin-path)"
TASK_TARGET_APP="$TASK_ROOT/build/知间.app"
# Never resolve the destination symlink into an installed copy.
mkdir -p "$TASK_ROOT/build"
TASK_STAGE="$(mktemp -d "$TASK_ROOT/build/.app-stage.XXXXXX")"
trap 'rm -rf "$TASK_STAGE"' EXIT
TASK_APP="$TASK_STAGE/知间.app"
mkdir -p "$TASK_APP/Contents/MacOS" "$TASK_APP/Contents/Resources"
cp "$TASK_BIN/ZhijianApp" "$TASK_APP/Contents/MacOS/ZhijianApp"
cp "$TASK_BIN/zhijian" "$TASK_APP/Contents/MacOS/zhijian"
cp -R "$TASK_BIN/Zhijian_DictionaryCore.bundle" "$TASK_APP/Contents/Resources/"
# Bundle the math runtime locally in the signed app's standard resource folder.
# The installed app must never fall back to the build machine's .build directory.
for TASK_RESOURCE in "$TASK_BIN/MathJaxSwift_MathJaxSwift.bundle" "$TASK_BIN/LaTeXSwiftUI_LaTeXSwiftUI.bundle"; do
    cp -R "$TASK_RESOURCE" "$TASK_APP/Contents/Resources/"
done
python3 "$TASK_ROOT/scripts/third-party-notices.py" "$TASK_APP/Contents/Resources/ThirdPartyNotices.txt"
cat > "$TASK_APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>ZhijianApp</string>
<key>CFBundleIdentifier</key><string>studio.zhijian.dictionary</string>
<key>CFBundleName</key><string>知间</string>
<key>CFBundleDisplayName</key><string>知间</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string>
<key>CFBundleVersion</key><string>2</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>NSHumanReadableCopyright</key><string>知间 — 个人概念词典</string>
</dict></plist>
PLIST
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $TASK_VERSION" "$TASK_APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $TASK_BUILD_NUMBER" "$TASK_APP/Contents/Info.plist"
if [[ ! -f "$TASK_APP/Contents/Resources/AppIcon.icns" ]]; then
    if [[ -f "$TASK_TARGET_APP/Contents/Resources/AppIcon.icns" ]]; then
        cp "$TASK_TARGET_APP/Contents/Resources/AppIcon.icns" "$TASK_APP/Contents/Resources/"
    else
        swift "$TASK_ROOT/scripts/make-icon.swift" "$TASK_ROOT/build/AppIcon.iconset"
        iconutil -c icns "$TASK_ROOT/build/AppIcon.iconset" -o "$TASK_APP/Contents/Resources/AppIcon.icns"
    fi
fi
chmod -R a+rX "$TASK_APP"
codesign --force --deep --sign - "$TASK_APP"
codesign --verify --deep --strict "$TASK_APP"
# Publish only a complete signed bundle; read-only SwiftPM resources are copied
# into a fresh staging directory on every build, never overwritten in place.
python3 - "$TASK_APP" "$TASK_TARGET_APP" <<'PY'
from pathlib import Path
import os, sys
source, target = map(Path, sys.argv[1:])
if target.is_symlink(): target.unlink()
elif target.exists():
    if not (target / "Contents/MacOS/ZhijianApp").is_file():
        raise SystemExit("构建路径已被其他文件占用")
    previous = source.parent / "previous.app"
    os.replace(target, previous)
    try:
        os.replace(source, target)
    except BaseException:
        os.replace(previous, target)
        raise
    sys.exit(0)
os.replace(source, target)
PY
print "已构建：$TASK_TARGET_APP"
