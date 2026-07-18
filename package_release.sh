#!/bin/zsh
set -euo pipefail

project_dir="${0:A:h}"
version="1.0.0"
release_dir="$project_dir/发布"
staging_dir="$project_dir/.release-staging"
dmg_path="$release_dir/轻览-v$version.dmg"

"$project_dir/build.sh"
mkdir -p "$release_dir"
rm -rf "$staging_dir"
mkdir -p "$staging_dir"
ditto "$project_dir/轻览.app" "$staging_dir/轻览.app"
ln -s /Applications "$staging_dir/Applications"
hdiutil create -volname "轻览" -srcfolder "$staging_dir" -ov -format UDZO "$dmg_path"
rm -rf "$staging_dir"

echo "安装包已生成：$dmg_path"
