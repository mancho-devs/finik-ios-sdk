#!/usr/bin/env bash
# Builds the Flutter module and prepares a Swift Package release of FinikIosSdk.
#
# Usage: scripts/release.sh <path-to-flutter-module> <sdk-version>
#   e.g. scripts/release.sh ../finik_sdk 4.4.2
#
# Steps:
#   1. `fvm flutter build ios-framework` (Release only) in the Flutter module.
#   2. Replaces FinikIosSdk/Frameworks with the fresh build (no leftovers from old builds).
#   3. Verifies every xcframework signature (Xcode/SPM reject broken ones).
#   4. If the Flutter engine changed: downloads Google's engine archive and updates
#      Package.swift (flutterEngineRevision + checksum).
#   5. Prints the git commands to tag and push the SDK release.
set -euo pipefail

MODULE_DIR=${1:?"path to Flutter module required"}
SDK_VERSION=${2:?"SDK version required, e.g. 4.4.2"}
REPO_ROOT=$(cd "$(dirname "$0")/.." && pwd)
FRAMEWORKS="$REPO_ROOT/FinikIosSdk/Frameworks"
BUILD_DIR="$REPO_ROOT/build/flutter-ios"

echo "==> Building Flutter module in $MODULE_DIR"
rm -rf "$BUILD_DIR"
(cd "$MODULE_DIR" && fvm flutter build ios-framework --no-debug --no-profile --output="$BUILD_DIR")
RELEASE_DIR="$BUILD_DIR/Release"

FLUTTER_INFO=$(cd "$MODULE_DIR" && fvm flutter --version --machine)
FLUTTER_VERSION=$(echo "$FLUTTER_INFO" | python3 -c 'import json,sys; print(json.load(sys.stdin)["frameworkVersion"])')
ENGINE_REVISION=$(echo "$FLUTTER_INFO" | python3 -c 'import json,sys; print(json.load(sys.stdin)["engineRevision"])')
echo "==> Flutter $FLUTTER_VERSION (engine $ENGINE_REVISION)"

echo "==> Replacing $FRAMEWORKS"
rm -rf "$FRAMEWORKS"
mkdir -p "$FRAMEWORKS"
for fw in "$RELEASE_DIR"/*.xcframework; do
  [ "$(basename "$fw")" = "Flutter.xcframework" ] && continue
  cp -R "$fw" "$FRAMEWORKS/"
done

echo "==> Verifying signatures"
for fw in "$FRAMEWORKS"/*.xcframework "$RELEASE_DIR/Flutter.xcframework"; do
  out=$(codesign -v "$fw" 2>&1 || true)
  case "$out" in
    "" | *"not signed at all"*) ;;
    *) echo "Broken signature: $out" >&2; exit 1 ;;
  esac
done

echo "==> Checking Package.swift lists every module framework"
for fw in "$FRAMEWORKS"/*.xcframework; do
  name=$(basename "$fw" .xcframework)
  grep -q "\"$name\"" "$REPO_ROOT/Package.swift" || { echo "Add \"$name\" to flutterModuleFrameworks in Package.swift" >&2; exit 1; }
done

CURRENT_ENGINE=$(sed -n 's/^let flutterEngineRevision = "\(.*\)"/\1/p' "$REPO_ROOT/Package.swift")
if [ "$CURRENT_ENGINE" != "$ENGINE_REVISION" ]; then
  echo "==> Engine changed ($CURRENT_ENGINE -> $ENGINE_REVISION): updating Package.swift"
  ZIP="$BUILD_DIR/flutter-engine.zip"
  curl -fL --retry 5 -C - -o "$ZIP" \
    "https://storage.googleapis.com/flutter_infra_release/flutter/$ENGINE_REVISION/ios-release/artifacts.zip"
  CHECKSUM=$(swift package compute-checksum "$ZIP")
  sed -i '' \
    -e "s|^// Flutter .* — \`flutter --version --machine\`.*|// Flutter $FLUTTER_VERSION — \`flutter --version --machine\` -> engineRevision|" \
    -e "s/^let flutterEngineRevision = .*/let flutterEngineRevision = \"$ENGINE_REVISION\"/" \
    -e "s/^let flutterChecksum = .*/let flutterChecksum = \"$CHECKSUM\"/" \
    "$REPO_ROOT/Package.swift"
fi

echo "==> Resolving package"
(cd "$REPO_ROOT" && swift package resolve >/dev/null && xcodebuild -scheme FinikIosSdk -destination 'generic/platform=iOS' build -quiet)

cat <<EOF

Done. Review, then publish the SDK:
  git add -A && git commit -m "Release $SDK_VERSION"
  git tag $SDK_VERSION && git push origin HEAD --tags
EOF
