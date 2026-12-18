#!/bin/bash
# Build and verify a local Apple Silicon release without a signing team.
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ "$(uname -m)" != arm64 ]]; then
    echo "Run this script in a native Apple Silicon terminal." >&2
    exit 1
fi

# Stage outside synced folders so Finder metadata cannot invalidate the signature.
stage=$(mktemp -d /private/tmp/LangSwitch.XXXXXXXX)
trap 'rm -rf "$stage"' EXIT
output="$PWD/build/release"
mkdir -p "$output"

common=(-project LangSwitch.xcodeproj -scheme LangSwitch
        -destination 'platform=macOS,arch=arm64' -derivedDataPath "$stage/dd"
        ARCHS=arm64 ONLY_ACTIVE_ARCH=YES)
xcodebuild "${common[@]}" -configuration Debug CODE_SIGNING_ALLOWED=NO test
xcodebuild "${common[@]}" -configuration Release CODE_SIGN_STYLE=Manual \
    CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO build

app="$stage/dd/Build/Products/Release/LangSwitch.app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
zip="LangSwitch-$version-arm64.zip"
ditto -c -k --norsrc --noextattr --keepParent "$app" "$stage/$zip"
ditto -x -k "$stage/$zip" "$stage/check"

# Validate the actual download, including the license and the signed entitlements.
bundle="$stage/check/LangSwitch.app"
codesign --verify --deep --strict --verbose=2 "$bundle"
codesign -dv "$bundle" 2>&1 | grep 'flags=.*runtime'
codesign -d --entitlements - --xml "$bundle" > "$stage/entitlements.plist"
plutil -convert xml1 "$stage/entitlements.plist"
plutil -convert xml1 -o "$stage/expected.plist" LangSwitch/LangSwitch.entitlements
cmp "$stage/expected.plist" "$stage/entitlements.plist"
cmp LICENSE "$bundle/Contents/Resources/LICENSE"
if [[ "$(lipo -archs "$bundle/Contents/MacOS/LangSwitch")" != arm64 ]]; then
    echo "Expected an arm64-only executable." >&2
    exit 1
fi

# Inspect the extracted bundle, including binary symbol tables.
if LC_ALL=C grep -ralF -e '/Users/' -e '/tmp/LangSwitch.' -e "$PWD/" -e "$stage/" "$bundle"; then
    echo "Local build paths found in the release bundle." >&2
    exit 1
else
    # grep returns 1 for no matches. Treat read errors as a failed check.
    [[ $? -eq 1 ]] || { echo "Could not scan release files." >&2; exit 1; }
fi

cd "$stage"
shasum -a 256 "$zip" > "$zip.sha256"
cp "$zip" "$zip.sha256" "$output/"
cd "$output"
shasum -a 256 -c "$zip.sha256"
echo "Release files: $output"
