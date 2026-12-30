#!/bin/sh
# Run the actual Xcode phase with a local CLI stub; never upload symbols.
set -eu
cd "$(dirname "$0")/.."
phase=$(plutil -extract objects.11EC48DC73F721BB50C94588.shellScript raw -o - Runner.xcodeproj/project.pbxproj)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/crashlytics.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
export SRCROOT="$PWD" PLATFORM_NAME=iphoneos CONFIGURATION=Release
export FLUTTER_APPLICATION_PATH="$tmp/Flutter App" FLUTTER_BUILD_DIR=build
export BUILD_ROOT="$tmp/DerivedData/Runner-id/Build/Intermediates.noindex/ArchiveIntermediates/Runner/BuildProductsPath"
export BUILD_DIR="$BUILD_ROOT" PODS_ROOT='' PATH="$tmp:$PATH"
cat > "$tmp/flutterfire" <<'STUB'
#!/bin/sh
[ "$1" = upload-crashlytics-symbols ] || exit 2
printf '%s\n' "$2"
exit "${CLI_STATUS:-0}"
STUB
chmod +x "$tmp/flutterfire"
check() {
  actual=$(/bin/sh -c "$phase")
  [ "$actual" = "--upload-symbols-script-path=$1" ] || {
    echo "Expected $1, got $actual" >&2
    exit 1
  }
}
relative=SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/run
flutter="$FLUTTER_APPLICATION_PATH/build/ios/$relative"
archive="$tmp/DerivedData/Runner-id/$relative"
mkdir -p "$(dirname "$flutter")" "$(dirname "$archive")"
if /bin/sh -c "$phase" 2>"$tmp/error"; then
  echo 'Missing SDK must fail the build' >&2
  exit 1
fi
grep -q 'Crashlytics/run not found' "$tmp/error"
touch "$flutter"
check "$flutter"
mv "$flutter" "$archive"
check "$archive"
PODS_ROOT="$tmp/Pods"
mkdir -p "$PODS_ROOT/FirebaseCrashlytics"
touch "$PODS_ROOT/FirebaseCrashlytics/run"
check "$PODS_ROOT/FirebaseCrashlytics/run"
[ -z "$(PLATFORM_NAME=iphonesimulator /bin/sh -c "$phase")" ]
status=0
CLI_STATUS=7 /bin/sh -c "$phase" >/dev/null || status=$?
[ "$status" = 7 ]
echo 'Crashlytics phase tests passed'
