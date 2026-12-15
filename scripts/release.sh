#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"
repo=GithubAnant/Allot
if [[ "${1:-}" == --publish ]]; then
  [[ -z "$(git status --porcelain)" && "$(git rev-parse HEAD)" == "$(git ls-remote origin refs/heads/main | cut -f1)" ]] || { echo "Push a clean main before publishing"; exit 1; }
  ./scripts/build-app.sh
fi
plist=dist/Allot.app/Contents/Info.plist
read_value() { plutil -extract "$1" raw "$plist"; }
version=$(read_value CFBundleShortVersionString)
build=$(read_value CFBundleVersion)
account=$(read_value CFBundleIdentifier)
tools=(.build/artifacts/*/Sparkle/bin)
[[ ${#tools} == 1 && "$("$tools/generate_keys" --account "$account" -p)" == "$(read_value SUPublicEDKey)" ]] || { echo "Wrong update signing key"; exit 1; }
(cd dist && shasum -a 256 -c Allot.zip.sha256)
staging=$(mktemp -d "$PWD/dist/check.XXXXXX")
ditto -xk dist/Allot.zip "$staging"
codesign --verify --deep --strict "$staging/Allot.app"
cmp "$plist" "$staging/Allot.app/Contents/Info.plist"
lipo "$staging/Allot.app/Contents/MacOS/Quota" -verify_arch arm64 x86_64
sign() { "$tools/sign_update" --account "$account" "$@"; }
signature=$(sign -p dist/Allot.zip)
sign --verify dist/Allot.zip "$signature"
cat >dist/appcast.xml <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" version="2.0">
<channel><title>Allot</title>
<item><title>Allot $version</title>
<pubDate>$(LC_ALL=C date -Ru)</pubDate>
<sparkle:version>$build</sparkle:version>
<sparkle:shortVersionString>$version</sparkle:shortVersionString>
<sparkle:minimumSystemVersion>$(read_value LSMinimumSystemVersion)</sparkle:minimumSystemVersion>
<enclosure url="https://github.com/$repo/releases/download/v$version/Allot.zip" sparkle:edSignature="$signature" length="$(stat -f %z dist/Allot.zip)" type="application/octet-stream"/>
</item></channel></rss>
XML
xmllint --noout dist/appcast.xml
if [[ "${1:-}" == --publish ]]; then
  gh release create "v$version" --repo "$repo" --target "$(git rev-parse HEAD)" --title "Allot $version" --latest \
    --notes "Universal app for macOS 14+. Unzip Allot.zip and move Allot.app to Applications. Ad-hoc signed, not notarized. [Install guide](https://github.com/$repo/blob/v$version/docs/INSTALL.md). Includes automatic update checks and signed updates." \
    dist/Allot.zip dist/Allot.zip.sha256 dist/appcast.xml
fi
