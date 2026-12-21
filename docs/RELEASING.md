# Releasing

A release is one file, `B-Side-<version>.dmg`: a universal app (Apple
silicon and Intel) signed with Developer ID and the hardened runtime,
notarised by Apple and stapled. A Mac opens it without a Gatekeeper warning.
Next to it goes `appcast.xml`, which tells the copies of B-Side already
installed that it is out: their updater (Sparkle) reads the newest
release's appcast once a day, if the user agreed, and installs the image
only when it carries the update key's signature.

`scripts/release.sh` does all of it. It needs three things set up once.

## Once on the Mac that releases

Both need membership in the Apple Developer Program.

**1. A Developer ID Application certificate.** In Xcode: Settings → Accounts
→ the team → Manage Certificates → **+** → Developer ID Application. Only
the team's Account Holder can make one. Check that it is there:

```bash
security find-identity -v -p codesigning
```

**2. Notary credentials in the keychain.** Make an app-specific password at
[account.apple.com](https://account.apple.com) (Sign-In and Security →
App-Specific Passwords), then store it; the command asks for the password,
so it is in no file and no shell history:

```bash
xcrun notarytool store-credentials b-side-notary --apple-id <your Apple ID> --team-id <your team ID>
```

The team ID is the ten characters in brackets at the end of the
certificate's name.

**3. The update key.** Unlike the first two, it needs no Apple account,
and it is needed for ad hoc releases too. Build once (`scripts/build.sh`)
so Sparkle's tools are downloaded, then make the key:

```bash
build/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys
```

The private half stays in the login keychain ("Private key for signing
Sparkle updates"); the command prints the public half. Put that in
`project.yml` as `SPARKLE_PUBLIC_KEY` and commit it. Back up the private
half (`generate_keys -x <file>` exports it, `-f <file>` imports it on
another Mac): **without it no update reaches anyone who has B-Side**, and a
new key means every user installs the next version by hand.

## Each release

```bash
scripts/release.sh 1.0.0
```

The script:
1. Refuses to start without the certificate, without the credentials,
   without the public update key, without `docs/releases/<version>.md`,
   with uncommitted changes, or in a shallow clone (the build number would
   be wrong).
2. Builds for arm64 and x86_64. The version is the argument; the build
   number is the number of commits. Then checks that the update key in the
   app is the public half of the keychain's.
3. Signs the app with the hardened runtime and a timestamp. B-Side has no
   entitlements: it is not sandboxed, and the page plays in WebKit's own
   processes.
4. Sends the app to the notary, waits (a few minutes), and staples the
   ticket to it.
5. Puts the app and a link to `/Applications` in a disk image, signs,
   notarises and staples the image, and asks Gatekeeper about it.
6. Signs the image with the update key and writes `dist/appcast.xml`: this
   release's version, build number and signature, and its notes from
   `docs/releases/<version>.md` up to `## Install`, which Sparkle shows
   before installing. The appcast is signed as a whole too. Both
   signatures are verified, and `scripts/check-appcast.sh` reads the
   appcast against the image: one item, the version and build number, the
   download address the release will have, the size, the notes.
7. Leaves `dist/B-Side-<version>.dmg`, the same image as
   `dist/B-Side.dmg`, the appcast, and prints the SHA-256.

All three files go into the release. The one without the version makes a link
that never changes and always gets the newest release, for the website and
the README:

```
https://github.com/anhile/b-side/releases/latest/download/B-Side.dmg
```

Then try the image as a user would: open it, drag B-Side to Applications,
start it. After that, tag and publish:

```bash
git tag v1.0.0 && git push origin v1.0.0
gh release create v1.0.0 dist/B-Side-1.0.0.dmg dist/B-Side.dmg dist/appcast.xml --title "B-Side 1.0.0" --notes-file docs/releases/1.0.0.md
```

The release's text is written beforehand in `docs/releases/<version>.md`,
with the image's SHA-256 in it. Tag the commit the image was built from.
Publish the release last: the moment it is the latest, every B-Side that
checks offers it. A draft or a pre-release is not "latest", and nobody is
offered it.

## Trying the script without Apple

```bash
scripts/release.sh 0.0.1 --adhoc
```

The same build, disk image and appcast, signed ad hoc and not notarised,
and without the hardened runtime: under it, library validation refuses
Sparkle.framework, which has no team to match when nothing is signed with
a certificate. To try it without the real update key:
`SPARKLE_PUBLIC_KEY=<a test public key> BSIDE_UPDATE_KEY_FILE=<its private
key file> scripts/release.sh 0.0.1 --adhoc`.

## Before there is a certificate

Releases are `--adhoc` images: unsigned downloads. A downloaded copy is
stopped by Gatekeeper ("Apple could not verify…"), and the user allows it
once in System Settings → Privacy & Security → Open Anyway. The README and
each release's text say so, and offer building from source instead: an app
built on one's own Mac is not quarantined, so Gatekeeper does not ask.

The update key is needed all the same: the appcast and the image are
signed with it, and B-Side installs nothing else. The steps, from the
commit that sets the version and the notes:

```bash
git switch main && git pull                    # the release commit, nothing changed
scripts/release.sh 1.0.0 --adhoc               # read any "warning:" lines
# put the printed SHA-256 into docs/releases/1.0.0.md, commit it
git tag v1.0.0 <the release commit> && git push origin main v1.0.0
gh release create v1.0.0 dist/B-Side-1.0.0.dmg dist/B-Side.dmg dist/appcast.xml --title "B-Side 1.0.0" --notes-file docs/releases/1.0.0.md
```

The SHA-256 commit changes no code, but it adds a commit: the tag goes on
the commit the image was built from, whose count is the build number in
the appcast.

Once it is out, B-Side's Check for Updates… on the new version should say
it is up to date; an error there means the appcast or its signature is
wrong, and `~/Library/Application Support/B-Side/events.log` has the
reason (lines starting `updates` or `error`).

## When the notary refuses

`notarytool` prints a submission ID. The reasons are in its log:

```bash
xcrun notarytool log <submission ID> --keychain-profile b-side-notary
```
