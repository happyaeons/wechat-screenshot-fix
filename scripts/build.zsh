#!/bin/zsh -f
set -euo pipefail
cd "${0:A:h:h}"
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
umask 022
mkdir -p build/cache downloads
stage=$(mktemp -d "$PWD/build/bundle-XXXXXXXX")
out="$stage/微信截图修复"
app="$out/微信截图修复.app"
contents="$app/Contents"
mkdir -p "$stage/AppIcon.iconset" "$contents/MacOS" "$contents/Resources"
for cmd in 修复微信截图.command 恢复上次配置.command; do
  /bin/zsh -fn "$cmd"
  install -m 755 "$cmd" "$out/$cmd"
done
install -m 644 修复微信截图.command "$contents/Resources/repair.command"
install -m 644 Sources/Info.plist "$contents/Info.plist"
plutil -lint "$contents/Info.plist"
flags=(-swift-version 5 -module-cache-path "$PWD/build/cache" -file-prefix-map "$PWD=.")
xcrun swiftc "${flags[@]}" scripts/Icon.swift -o "$stage/icon"
"$stage/icon" "$stage/AppIcon.iconset"
iconutil -c icns -o "$contents/Resources/AppIcon.icns" "$stage/AppIcon.iconset"
for arch in arm64 x86_64; do
  xcrun swiftc "${flags[@]}" -O -parse-as-library -target "$arch-apple-macos13.0" Sources/main.swift Sources/StarPrompt.swift -o "$stage/$arch"
done
lipo -create "$stage/arm64" "$stage/x86_64" -output "$contents/MacOS/WindowRepair"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --all-architectures --strict "$app"
# Retarget the language links for the two offline guides.
sed 's|([.]/README[.]en[.]md)|(./UserGuide.md)|g' README.md > "$out/使用说明.md"
sed 's|([.]/README[.]md)|(./使用说明.md)|g' README.en.md > "$out/UserGuide.md"
archive=WeChatWindowRepair-macOS.zip
ditto -c -k --keepParent --norsrc --noextattr --noqtn "$out" "$stage/$archive"
mkdir "$stage/check"
ditto -x -k "$stage/$archive" "$stage/check"
extracted="$stage/check/微信截图修复"
codesign --verify --strict --all-architectures "$extracted/微信截图修复.app"
cmp 修复微信截图.command "$extracted/微信截图修复.app/Contents/Resources/repair.command"
for cmd in 修复微信截图.command 恢复上次配置.command; do
  test -x "$extracted/$cmd"
  cmp "$cmd" "$extracted/$cmd"
done
mv "$stage/$archive" "downloads/$archive"
(cd downloads && shasum -a 256 "$archive" > "$archive.sha256")
print -r -- "$out" > build/latest.txt
print -r -- "$out"
