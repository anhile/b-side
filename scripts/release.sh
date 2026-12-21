#!/bin/bash
# Builds a release of B-Side: a universal app signed with Developer ID and the
# hardened runtime, notarised by Apple and stapled, in a disk image; and the
# appcast that tells B-Side's updater (Sparkle) about it, both signed with
# the update key.
#
#   scripts/release.sh 1.0.0           the real thing, into dist/B-Side-1.0.0.dmg,
#                                      and a copy as dist/B-Side.dmg for the
#                                      link that always gets the latest
#   scripts/release.sh 1.0.0 --adhoc   the same steps without a certificate and
#                                      without Apple, to try the script itself
#
# Needs once on this Mac (docs/RELEASING.md):
#   - a "Developer ID Application" certificate in the keychain
#   - notary credentials stored as the keychain profile "b-side-notary"
#   - the update key, made by Sparkle's generate_keys, in the keychain
# BSIDE_SIGN_IDENTITY and BSIDE_NOTARY_PROFILE name others; BSIDE_UPDATE_KEY_FILE
# names a file with the private update key instead of the keychain's.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${1:-}"
ADHOC="${2:-}"
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "usage: scripts/release.sh <version, as 1.0.0> [--adhoc]" >&2
  exit 2
fi

# xcode-select may still point at the Command Line Tools; use Xcode.app directly.
if ! xcodebuild -version >/dev/null 2>&1; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

PROFILE="${BSIDE_NOTARY_PROFILE:-b-side-notary}"
if [[ "$ADHOC" == "--adhoc" ]]; then
  IDENTITY="-"
else
  IDENTITY="${BSIDE_SIGN_IDENTITY:-$(security find-identity -v -p codesigning \
    | sed -n 's/.*"\(Developer ID Application: .*\)"/\1/p' | head -1)}"
  if [[ -z "$IDENTITY" ]]; then
    echo "No Developer ID Application certificate in the keychain. See docs/RELEASING.md." >&2
    exit 1
  fi
  # Fail now, not after the build, when the notary credentials are missing.
  if ! xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1; then
    echo "No notary credentials under the keychain profile \"$PROFILE\". See docs/RELEASING.md." >&2
    exit 1
  fi
  if [[ -n "$(git status --porcelain)" ]]; then
    echo "The working tree has changes; a release is built from a commit." >&2
    exit 1
  fi
fi
# An ad hoc build is also how a release goes out before there is a
# certificate (docs/RELEASING.md), so say what the real path refuses.
if [[ "$IDENTITY" == "-" && -n "$(git status --porcelain)" ]]; then
  echo "warning: the working tree has changes; a release is built from a commit." >&2
fi
if [[ ! -f "docs/releases/$VERSION.md" ]]; then
  if [[ "$IDENTITY" != "-" ]]; then
    echo "No docs/releases/$VERSION.md: the appcast shows its notes before installing." >&2
    exit 1
  fi
  echo "warning: no docs/releases/$VERSION.md, so the appcast will carry no notes." >&2
fi

# The updater installs only what this key signed; without it a release
# would reach no one who has B-Side already.
KEY_ARGS=()
[[ -n "${BSIDE_UPDATE_KEY_FILE:-}" ]] && KEY_ARGS=(--ed-key-file "$BSIDE_UPDATE_KEY_FILE")
if ! grep -qE 'SPARKLE_PUBLIC_KEY: "?[A-Za-z0-9+/]{43}=' project.yml && [[ -z "${SPARKLE_PUBLIC_KEY:-}" ]]; then
  echo "No public update key in project.yml (SPARKLE_PUBLIC_KEY). See docs/RELEASING.md." >&2
  exit 1
fi

# The build number is the count of commits, and Sparkle offers an update
# only when the appcast's number is higher than the installed one. A shallow
# clone counts only what it fetched, and its release would never be offered.
if [[ "$(git rev-parse --is-shallow-repository)" == "true" ]]; then
  echo "This clone is shallow, so the commit count is not the build number. Run: git fetch --unshallow" >&2
  exit 1
fi
BUILD_NUMBER="$(git rev-list --count HEAD)"
DERIVED="build/release"
APP="$DERIVED/Build/Products/Release/B-Side.app"
DIST="dist"
STAGE="$DIST/stage"
DMG="$DIST/B-Side-$VERSION.dmg"

echo "Building B-Side $VERSION ($BUILD_NUMBER), arm64 and x86_64"
xcodegen generate --quiet
xcodebuild -project BSide.xcodeproj -scheme BSide -configuration Release \
  -destination "generic/platform=macOS" -derivedDataPath "$DERIVED" -quiet \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
  MARKETING_VERSION="$VERSION" CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  ${SPARKLE_PUBLIC_KEY:+SPARKLE_PUBLIC_KEY="$SPARKLE_PUBLIC_KEY"} \
  clean build
SPARKLE_BIN="$DERIVED/SourcePackages/artifacts/sparkle/Sparkle/bin"

# The key in the app must be the public half of the key that signs below:
# otherwise every B-Side that has this version refuses all later updates.
APP_KEY="$(/usr/libexec/PlistBuddy -c "Print :SUPublicEDKey" "$APP/Contents/Info.plist")"
if [[ -z "${BSIDE_UPDATE_KEY_FILE:-}" ]]; then
  SIGNING_KEY="$("$SPARKLE_BIN/generate_keys" -p | tail -1 | tr -d '[:space:]')"
  if [[ "$APP_KEY" != "$SIGNING_KEY" ]]; then
    echo "The app's update key ($APP_KEY) is not the keychain's ($SIGNING_KEY). See docs/RELEASING.md." >&2
    exit 1
  fi
fi

rm -rf "$DIST"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/B-Side.app"

# Signing again drops the build's get-task-allow entitlement, which the notary
# refuses. Inside out: the widget extension first, with its entitlements
# (the sandbox and the app's message port), then the app, which needs none.
echo "Signing as: $IDENTITY"
sign() { # bundle, then codesign options
  local bundle=$1; shift
  if [[ "$IDENTITY" == "-" ]]; then
    # Without the hardened runtime: under it, library validation refuses
    # Sparkle.framework, signed apart and with no team. Only the notary
    # needs the runtime, and an ad hoc build never goes there.
    codesign --force "$@" --sign - "$bundle"
  else
    codesign --force --options runtime --timestamp "$@" --sign "$IDENTITY" "$bundle"
  fi
}
sign "$STAGE/B-Side.app/Contents/PlugIns/BSideWidget.appex" --entitlements Support/BSideWidget.entitlements
# Sparkle's helpers, as its documentation lists them for Developer ID: the
# downloader keeps its entitlements; then the framework around them.
SPARKLE="$STAGE/B-Side.app/Contents/Frameworks/Sparkle.framework/Versions/B"
sign "$SPARKLE/XPCServices/Installer.xpc"
sign "$SPARKLE/XPCServices/Downloader.xpc" --preserve-metadata=entitlements
sign "$SPARKLE/Autoupdate"
sign "$SPARKLE/Updater.app"
sign "$STAGE/B-Side.app/Contents/Frameworks/Sparkle.framework"
sign "$STAGE/B-Side.app"
codesign --verify --deep --strict "$STAGE/B-Side.app"

notarise() {
  xcrun notarytool submit "$1" --keychain-profile "$PROFILE" --wait
}

# The app is notarised and stapled on its own first, so the copy a user drags
# out of the image opens without asking Apple, even offline.
if [[ "$IDENTITY" != "-" ]]; then
  echo "Notarising the app"
  ditto -c -k --keepParent "$STAGE/B-Side.app" "$DIST/B-Side.zip"
  notarise "$DIST/B-Side.zip"
  xcrun stapler staple "$STAGE/B-Side.app"
  rm "$DIST/B-Side.zip"
fi

ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "B-Side" -srcfolder "$STAGE" -format UDZO -quiet "$DMG"
rm -rf "$STAGE"

if [[ "$IDENTITY" != "-" ]]; then
  codesign --timestamp --sign "$IDENTITY" "$DMG"
  echo "Notarising the disk image"
  notarise "$DMG"
  xcrun stapler staple "$DMG"
  spctl --assess --type open --context context:primary-signature --verbose "$DMG"
fi

# The same image under a name without the version: as a release's asset,
# releases/latest/download/B-Side.dmg always gets the newest.
cp "$DMG" "$DIST/B-Side.dmg"

# The appcast, also an asset of the release: the updater reads
# releases/latest/download/appcast.xml. One item, this release; its notes
# are docs/releases/<version>.md up to "## Install", which is for a first
# download. The image's signature goes in the item, and the feed is signed
# as a whole, so neither the image nor the notes can be swapped.
echo "Writing the appcast"
ENCLOSURE="$("$SPARKLE_BIN/sign_update" ${KEY_ARGS[@]+"${KEY_ARGS[@]}"} "$DMG")"
NOTES="docs/releases/$VERSION.md"
[[ -f "$NOTES" ]] || NOTES=/dev/null
python3 - "$VERSION" "$BUILD_NUMBER" "$ENCLOSURE" "$NOTES" > "$DIST/appcast.xml" <<'PY'
import email.utils, html, re, sys
version, build, enclosure, notes_path = sys.argv[1:]

def inline(text):
    text = html.escape(text, quote=False)
    text = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", text)
    text = re.sub(r"`(.+?)`", r"<code>\1</code>", text)
    return re.sub(r"\[(.+?)\]\((https://[^)]+)\)", r'<a href="\2">\1</a>', text)

# Paragraphs, "## " headings and "- " lists: all the release notes use.
blocks, block = [], []
for line in open(notes_path).read().split("\n## Install")[0].splitlines()[1:]:
    if line.strip():
        block.append(line)
    elif block:
        blocks.append(block); block = []
if block: blocks.append(block)
parts = []
for block in blocks:
    if block[0].startswith("## "):
        parts.append("<h3>%s</h3>" % inline(block[0][3:]))
    elif block[0].startswith("- "):
        items = []
        for l in block:
            if l.startswith("- "): items.append(l[2:].strip())
            else: items[-1] += " " + l.strip()
        parts.append("<ul>%s</ul>" % "".join("<li>%s</li>" % inline(i) for i in items))
    else:
        parts.append("<p>%s</p>" % inline(" ".join(l.strip() for l in block)))

print(f"""<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>B-Side</title>
    <item>
      <title>B-Side {version}</title>
      <pubDate>{email.utils.formatdate()}</pubDate>
      <sparkle:version>{build}</sparkle:version>
      <sparkle:shortVersionString>{version}</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>14.0</sparkle:minimumSystemVersion>
      <description><![CDATA[{"".join(parts)}]]></description>
      <enclosure url="https://github.com/anhile/b-side/releases/download/v{version}/B-Side-{version}.dmg" type="application/octet-stream" {enclosure}/>
    </item>
  </channel>
</rss>""")
PY
"$SPARKLE_BIN/sign_update" ${KEY_ARGS[@]+"${KEY_ARGS[@]}"} "$DIST/appcast.xml" >/dev/null

# Read back what the updater will check: both signatures with the key, then
# the appcast against the image (scripts/check-appcast.sh).
SIGNATURE="$(sed -n 's/.*sparkle:edSignature="\([^"]*\)".*/\1/p' <<<"$ENCLOSURE")"
"$SPARKLE_BIN/sign_update" ${KEY_ARGS[@]+"${KEY_ARGS[@]}"} --verify "$DMG" "$SIGNATURE"
"$SPARKLE_BIN/sign_update" ${KEY_ARGS[@]+"${KEY_ARGS[@]}"} --verify "$DIST/appcast.xml"
scripts/check-appcast.sh "$VERSION" "$BUILD_NUMBER"

echo "Done: $DMG, $DIST/B-Side.dmg and $DIST/appcast.xml"
shasum -a 256 "$DMG"
