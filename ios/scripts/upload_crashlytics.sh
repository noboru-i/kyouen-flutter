#!/bin/sh
set -e
[ "$PLATFORM_NAME" != iphonesimulator ] || exit 0

PATH="$PATH:$FLUTTER_ROOT/bin:${PUB_CACHE:-$HOME/.pub-cache}/bin"
# Flutter passes -clonedSourcePackagesDirPath even when archiving under DerivedData.
build=${FLUTTER_BUILD_DIR:-build}
case "$build" in
  /*) ;;
  *) build="${FLUTTER_APPLICATION_PATH:-$SRCROOT/..}/$build" ;;
esac
relative=SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/run
if [ -n "$PODS_ROOT" ] && [ -f "$PODS_ROOT/FirebaseCrashlytics/run" ]; then
  script="$PODS_ROOT/FirebaseCrashlytics/run"
elif [ -f "$build/ios/$relative" ]; then
  script="$build/ios/$relative"
elif [ -n "$BUILD_DIR" ] && [ -f "$BUILD_DIR/$relative" ]; then
  script="$BUILD_DIR/$relative"
else
  script="${BUILD_ROOT%/Build/*}/$relative"
fi
if [ ! -f "$script" ]; then
  echo 'error: Crashlytics/run not found in CocoaPods, Flutter or Xcode Swift packages' >&2
  exit 1
fi

flutterfire upload-crashlytics-symbols \
  --upload-symbols-script-path="$script" --platform=ios \
  --apple-project-path="$SRCROOT" --env-platform-name="$PLATFORM_NAME" \
  --env-configuration="$CONFIGURATION" --env-project-dir="$PROJECT_DIR" \
  --env-built-products-dir="$BUILT_PRODUCTS_DIR" \
  --env-dwarf-dsym-folder-path="$DWARF_DSYM_FOLDER_PATH" \
  --env-dwarf-dsym-file-name="$DWARF_DSYM_FILE_NAME" \
  --env-infoplist-path="$INFOPLIST_PATH" --default-config=default
