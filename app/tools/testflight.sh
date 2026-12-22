#!/bin/zsh
# Sends a build to App Store Connect. Run from app/:
#   zsh tools/testflight.sh --testers    for TestFlight, with Settings' "Test builds only" section
#   zsh tools/testflight.sh              for App Review and the App Store, without it
# It archives a release build, then uploads it. `--archive-only` as well stops before the upload.
#
# Signs in with an App Store Connect API key when there is one (20 November 2026), since the command line
# cannot always use the Apple Account signed in to Xcode. The key stays outside the repository:
#   ~/.appstoreconnect/private_keys/AuthKey_<KEY ID>.p8
#   ~/.appstoreconnect/puggle.env, with ASC_KEY_ID=… and ASC_ISSUER_ID=…
# Without them it falls back to the Apple Account signed in to Xcode.
set -e
cd "$(dirname "$0")/.."
testers=() archive_only=
for option in "$@"; do
  case $option in
    --testers) testers=('SWIFT_ACTIVE_COMPILATION_CONDITIONS=$(inherited) TESTERS') ;;
    --archive-only) archive_only=1 ;;
    *) echo "Unknown option $option. Use --testers, --archive-only or neither."; exit 1 ;;
  esac
done
if [[ -n "$testers" ]]; then echo "A build for testers: not for App Review."
else echo "A build for App Review: no \"Test builds only\" section. Add --testers for one with it."; fi
zsh tools/sync-branches.sh --check || { echo "Bring the Watch work in before building."; exit 1 }
# While this runs, the branch sync leaves both checkouts alone, so the files can't change under the archive.
lock="$(cd "$(git rev-parse --git-common-dir)" && pwd)/puggle-archive.lock"
echo $$ > "$lock"
trap 'rm -f "$lock"' EXIT

auth=()
if [[ -f ~/.appstoreconnect/puggle.env ]]; then
  source ~/.appstoreconnect/puggle.env
  key=~/.appstoreconnect/private_keys/AuthKey_${ASC_KEY_ID}.p8
  if [[ -n "$ASC_KEY_ID" && -n "$ASC_ISSUER_ID" && -f $key ]]; then
    auth=(-authenticationKeyPath $key -authenticationKeyID $ASC_KEY_ID -authenticationKeyIssuerID $ASC_ISSUER_ID)
    echo "Signing in with the App Store Connect key $ASC_KEY_ID."
  else
    echo "~/.appstoreconnect/puggle.env needs ASC_KEY_ID and ASC_ISSUER_ID, and the key file beside it. Using Xcode's account."
  fi
fi

rm -rf build/Puggle.xcarchive build/export
echo "Archiving…"
xcodebuild -project Puggle.xcodeproj -scheme Puggle -configuration Release \
  -destination generic/platform=iOS -archivePath build/Puggle.xcarchive \
  -allowProvisioningUpdates $auth $testers archive | grep -E "error|ARCHIVE" || true
[[ -d build/Puggle.xcarchive/Products/Applications/Puggle.app ]] || { echo "The archive failed."; exit 1 }
# The section's own words are in the app only when it was built for testers.
found=; grep -qa "as a rough storyboard" build/Puggle.xcarchive/Products/Applications/Puggle.app/Puggle && found=1
if [[ -n "$testers" && -z "$found" ]]; then echo "Stopped: the testers' section is missing."; exit 1; fi
if [[ -z "$testers" && -n "$found" ]]; then echo "Stopped: the testers' section is still in it."; exit 1; fi
if [[ -n "$archive_only" ]]; then echo "Archived to build/Puggle.xcarchive. Nothing uploaded."; exit 0; fi
echo "Uploading to App Store Connect…"
xcodebuild -exportArchive -archivePath build/Puggle.xcarchive \
  -exportOptionsPlist ExportOptions.plist -exportPath build/export \
  -allowProvisioningUpdates $auth | grep -E "error|EXPORT|Upload" || true
echo "Done. The build shows in TestFlight after Apple has processed it, usually within half an hour."
