#!/bin/bash
# Checks dist/appcast.xml against the image next to it, before they go into a
# release. scripts/release.sh runs it last; it also runs on its own, on any
# machine with Python 3:
#
#   scripts/check-appcast.sh 0.4.0         the appcast and images in dist/
#   scripts/check-appcast.sh 0.4.0 412     and the build number they must carry
#
# It reads what a Mac with B-Side will read: one item, this version, a build
# number (Sparkle compares it with CFBundleVersion), the download address the
# release will have, the image's size and EdDSA signature, release notes, and
# the same lowest macOS as project.yml. Whether the signatures verify against
# the update key is sign_update's job, on the Mac that has the key.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${1:-}"
BUILD="${2:-}"
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "usage: scripts/check-appcast.sh <version, as 1.0.0> [build number]" >&2
  exit 2
fi

python3 -I - "$VERSION" "$BUILD" dist/appcast.xml "dist/B-Side-$VERSION.dmg" dist/B-Side.dmg project.yml <<'PY'
import email.utils, filecmp, os, re, sys
import xml.etree.ElementTree as ET

version, build, appcast, dmg, latest, project = sys.argv[1:]
SPARKLE = "{http://www.andymatuschak.org/xml-namespaces/sparkle}"
problems, notes = [], []

def text(item, tag):
    found = item.find(SPARKLE + tag)
    return (found.text or "").strip() if found is not None else ""

for path in (appcast, dmg):
    if not os.path.isfile(path):
        sys.exit(f"Missing {path}: build the release first (scripts/release.sh {version}).")

try:
    channel = ET.parse(appcast).getroot().find("channel")
except ET.ParseError as error:
    sys.exit(f"{appcast} is not well-formed XML: {error}")
items = channel.findall("item") if channel is not None else []
if len(items) != 1:
    sys.exit(f"{appcast} has {len(items)} items; it should have one, this release.")
item = items[0]

if text(item, "shortVersionString") != version:
    problems.append(f"the version is {text(item, 'shortVersionString')!r}, not {version}")
number = text(item, "version")
if not number.isdigit() or int(number) < 1:
    problems.append(f"the build number is {number!r}, not a positive whole number")
elif build and number != build:
    problems.append(f"the build number is {number}, not {build}")

if not email.utils.parsedate(item.findtext("pubDate") or ""):
    problems.append("the date is missing or not in RSS form")

target = re.search(r'macOS:\s*"?([0-9.]+)', open(project).read())
lowest = text(item, "minimumSystemVersion")
if target and lowest != target.group(1):
    problems.append(f"the lowest macOS is {lowest!r}, project.yml says {target.group(1)}")

enclosure = item.find("enclosure")
if enclosure is None:
    problems.append("there is no enclosure, so nothing to download")
else:
    url = f"https://github.com/anhile/b-side/releases/download/v{version}/B-Side-{version}.dmg"
    if enclosure.get("url") != url:
        problems.append(f"the download is {enclosure.get('url')!r}, the release will have {url}")
    size = os.path.getsize(dmg)
    if enclosure.get("length") != str(size):
        problems.append(f"the length is {enclosure.get('length')!r}, the image has {size} bytes")
    # An Ed25519 signature is 64 bytes: 88 characters of base64.
    if not re.fullmatch(r"[A-Za-z0-9+/]{86}==", enclosure.get(SPARKLE + "edSignature") or ""):
        problems.append("the image's EdDSA signature is missing or malformed")

description = (item.findtext("description") or "").strip()
if not description:
    notes.append(f"no release notes: docs/releases/{version}.md was missing when the appcast was written")
elif "Open Anyway" in description or "SHA-256" in description:
    problems.append("the notes go past \"## Install\"; the install steps are for a first download")

if os.path.isfile(latest) and not filecmp.cmp(dmg, latest, shallow=False):
    problems.append(f"{latest} is not the same image as {dmg}")

for note in notes:
    print("warning:", note, file=sys.stderr)
if problems:
    print(f"{appcast} is not ready:", file=sys.stderr)
    for problem in problems:
        print(" -", problem, file=sys.stderr)
    sys.exit(1)
print(f"{appcast}: B-Side {version} ({number}), {os.path.getsize(dmg)} bytes, signed image, notes {'present' if description else 'MISSING'}")
PY
