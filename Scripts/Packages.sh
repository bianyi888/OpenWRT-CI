#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

#安装和更新软件包
UPDATE_PACKAGE() {
	local PKG_NAME=$1
	local PKG_REPO=$2
	local PKG_BRANCH=$3
	local PKG_SPECIAL=$4
	local PKG_LIST=("$PKG_NAME" $5)  # 第5个参数为自定义名称列表
	local PKG_EXCLUDE=($6)         # 第6个参数为清理白名单（精确目录名），防止短匹配模式误伤无辜包
	                              # 例: 第5参数里的 "dae" 会命中 feeds/packages/libs/libdaemon（avahi-dbus 的依赖），
	                              #     必须用第6参数 "libdaemon" 把它排除，否则 avahi 编译报 libdaemon >= 0.14 缺失
	local REPO_NAME=${PKG_REPO#*/}
	local REPO_PATH="./package/$REPO_NAME"

	echo " "

	# 删除本地可能存在的不同名称的软件包
	for NAME in "${PKG_LIST[@]}"; do
		# 查找匹配的目录
		echo "Search directory: $NAME"
		local FOUND_DIRS=$(find ./feeds/luci/ ./feeds/packages/ -maxdepth 3 -type d -iname "*$NAME*" 2>/dev/null)

		# 删除找到的目录（白名单里的精确目录名跳过不删）
		if [ -n "$FOUND_DIRS" ]; then
			while read -r DIR; do
				local BASE_DIR=$(basename "$DIR")
				local SKIP_DIR=false
				for EX in "${PKG_EXCLUDE[@]}"; do
					if [[ "$BASE_DIR" == "$EX" ]]; then
						SKIP_DIR=true
						break
					fi
				done
				if $SKIP_DIR; then
					echo "Skip excluded directory: $DIR"
				else
					rm -rf "$DIR"
					echo "Delete directory: $DIR"
				fi
			done <<< "$FOUND_DIRS"
		else
			echo "Not fonud directory: $NAME"
		fi
	done

	# 克隆 GitHub 仓库
	git clone --depth=1 --single-branch --branch $PKG_BRANCH "https://github.com/$PKG_REPO.git" $REPO_PATH

	# 处理克隆的仓库
	if [[ "$PKG_SPECIAL" == "pkg" ]]; then
		find $REPO_PATH/*/ -maxdepth 3 -type d -iname "*$PKG_NAME*" -prune -exec cp -rf {} ./package \;
		rm -rf $REPO_PATH
	fi
}

# 调用示例
# UPDATE_PACKAGE "OpenAppFilter" "destan19/OpenAppFilter" "master" "" "custom_name1 custom_name2"
# UPDATE_PACKAGE "open-app-filter" "destan19/OpenAppFilter" "master" "" "luci-app-appfilter oaf" 这样会把原有的open-app-filter，luci-app-appfilter，oaf相关组件删除，不会出现coremark错误。

# UPDATE_PACKAGE "包名" "项目地址" "项目分支" "pkg，可选，从大杂烩中单独提取包名插件" "清理列表，可选" "清理白名单，可选"
# 第6参数为清理白名单（空格分隔的精确目录名）：第5参数的短 token（如 "dae"）会用 *$NAME* 模糊匹配，
# 可能误伤 feeds 里无辜的包（如 feeds/packages/libs/libdaemon），白名单里的目录会被跳过不删。
UPDATE_PACKAGE "argon" "sbwml/luci-theme-argon" "openwrt-25.12"
if [[ "${WRT_THEME:-}" != maofan ]]; then
	UPDATE_PACKAGE "aurora" "eamonxg/luci-theme-aurora" "master"
	UPDATE_PACKAGE "aurora-config" "eamonxg/luci-app-aurora-config" "master"
fi
UPDATE_PACKAGE "fluent" "LazuliKao/luci-theme-fluent" "main"
UPDATE_PACKAGE "footstrap" "VizzleTF/luci-theme-footstrap" "main"
UPDATE_PACKAGE "kucat" "sirpdboy/luci-theme-kucat" "master"
UPDATE_PACKAGE "kucat-config" "sirpdboy/luci-app-kucat-config" "master"
UPDATE_PACKAGE "shadcn" "eamonxg/luci-theme-shadcn" "main"
if [[ "${WRT_THEME:-}" == maofan ]]; then
	# Pin the theme to the reviewed upstream v1.3.6 release.
	MAOFAN_REV=a919f4376efcd5f7974105e0faa5c99c0899cd62
	(
		set -e
		MAOFAN_SRC=$(mktemp -d) || exit 1
		trap 'rm -rf -- "$MAOFAN_SRC"' EXIT
		git clone --depth=1 --branch v1.3.6 https://github.com/huladabang/luci-theme-maofan.git "$MAOFAN_SRC" || exit 1
		test "$(git -C "$MAOFAN_SRC" rev-parse HEAD)" = "$MAOFAN_REV" || exit 1
		mkdir -p ./package || exit 1
		# Copy only the pinned theme, dashboard, collector and STUN packages.
		for MAOFAN_PKG in luci-theme-maofan luci-app-maofan maofan-data maofan-stun; do
			test -f "$MAOFAN_SRC/packages/$MAOFAN_PKG/Makefile" || exit 1
			cp -a "$MAOFAN_SRC/packages/$MAOFAN_PKG" ./package/ || exit 1
		done
		# Upstream's IPK packer sets this mode; preserve it in source builds too.
		chmod 0755 ./package/maofan-data/root/etc/init.d/maofan-collector || exit 1
	) || exit 1
else
	UPDATE_PACKAGE "vantage" "anothaDev/luci-theme-vantage" "main"
fi

UPDATE_PACKAGE "momo" "nikkinikki-org/OpenWrt-momo" "main"
UPDATE_PACKAGE "nikki" "nikkinikki-org/OpenWrt-nikki" "main"
UPDATE_PACKAGE "openclash" "vernesong/OpenClash" "dev" "pkg"
UPDATE_PACKAGE "passwall" "Openwrt-Passwall/openwrt-passwall" "main" "pkg"
UPDATE_PACKAGE "passwall2" "Openwrt-Passwall/openwrt-passwall2" "main" "pkg"

UPDATE_PACKAGE "diskmanager" "4IceG/luci-app-mini-diskmanager" "main"
UPDATE_PACKAGE "easytier" "EasyTier/luci-app-easytier" "main"
UPDATE_PACKAGE "qmodem" "FUjr/QModem" "main"
UPDATE_PACKAGE "viking" "VIKINGYFY/packages" "main" "" "axonhub gecoosac miniupnpd luci-app-homeproxy luci-app-timewol luci-app-upnp luci-app-wolplus luci-app-wolultra"

# sing-box 用 feeds 官方包并 bump 到最新稳定版 1.14.12（去掉 reF1nd，官方内核）
# viking 克隆包里的 sing-box 是 1.15 预发布线，必须删掉避免与 feeds 包重名
rm -rf ./package/packages/sing-box
SINGBOX_MAKEFILE="./feeds/packages/net/sing-box/Makefile"
if [ -f "$SINGBOX_MAKEFILE" ]; then
	sed -i "s/^PKG_VERSION:=.*/PKG_VERSION:=1.14.12/" "$SINGBOX_MAKEFILE"
	sed -i "s/^PKG_HASH:=.*/PKG_HASH:=ea288734cd179247ddf340053c51f67b3cab3fec9ef0cd5cc7a4ab16d81f2c12/" "$SINGBOX_MAKEFILE"
	echo "sing-box bumped to official 1.14.12"
else
	echo "ERROR: feeds sing-box Makefile not found" >&2
	exit 1
fi

# PS Portal 越狱插件（固定提交，整目录拷入 package/，不用 UPDATE_PACKAGE 的 pkg 提取模式）
# 私有资产（TLS 私钥/ADB 密钥）经 GitHub Secret PSPORTAL_KEYS_B64 注入，不进仓库；
# 两个 APK 为公开 release，构建时下载并校验 sha256。
(
	set -e
	PSPORTAL_REV=134817c9fe3effd02bf339c0001219b77e7c9bf7
	PSPORTAL_SRC=$(mktemp -d)
	trap 'rm -rf -- "$PSPORTAL_SRC"' EXIT
	git clone -q https://github.com/xbcyl813/openwrt-psportal-jailbreak.git "$PSPORTAL_SRC"
	git -C "$PSPORTAL_SRC" checkout -q "$PSPORTAL_REV"
	test "$(git -C "$PSPORTAL_SRC" rev-parse HEAD)" = "$PSPORTAL_REV"
	test -f "$PSPORTAL_SRC/openwrt-psportal-jailbreak/Makefile"
	# 修复 LuCI「唤醒后打开的应用」下拉空值拦截保存：空值按默认 auto 处理
	python3 - "$PSPORTAL_SRC/openwrt-psportal-jailbreak/files/usr/share/luci-static/resources/view/psportal-jailbreak/main.js" <<'PYEOF'
import sys
from pathlib import Path
p = Path(sys.argv[1])
s = p.read_text(encoding="utf-8")
old = "\t\to.default = 'auto';\n\t\to.rmempty = false;"
new = "\t\to.default = 'auto';\n\t\to.rmempty = true;"
if new in s:
    print("wake_app rmempty patch already applied")
elif old in s:
    assert s.count(old) == 1, "wake_app patch context not unique"
    p.write_text(s.replace(old, new), encoding="utf-8")
    print("wake_app rmempty patch applied")
else:
    sys.exit("ERROR: wake_app patch context not found")
assert new in p.read_text(encoding="utf-8"), "wake_app patch verify failed"
PYEOF
	cp -a "$PSPORTAL_SRC/openwrt-psportal-jailbreak" ./package/
	ASSET_DIR="./package/openwrt-psportal-jailbreak/files/usr/share/psportal"
	test -d "$ASSET_DIR"
	if [ -z "${PSPORTAL_KEYS_B64:-}" ]; then
		echo "ERROR: PSPORTAL_KEYS_B64 secret missing" >&2
		exit 1
	fi
	printf '%s' "$PSPORTAL_KEYS_B64" | base64 -d | tar -xzf - -C "$ASSET_DIR"
	chmod 600 "$ASSET_DIR/leaf_key.pem" "$ASSET_DIR/adbkey"
	curl -fsSL -o "$ASSET_DIR/psportal-console.apk" \
		https://github.com/Axixi2233/psportal-console/releases/download/1.3.1/psportal-console-1.3.1.apk
	curl -fsSL -o "$ASSET_DIR/vulcan-launcher.apk" \
		https://github.com/krishnanunnir/vulcan-launcher/releases/download/v0.38/vulcan-launcher.apk
	echo "01bce1d76ba71378c83a5f5f33e525351f6658a4a651cbb1216f94dea11f8091  $ASSET_DIR/psportal-console.apk" | sha256sum -c -
	echo "c576b06a9ce2363e16aea1d517bbe9994d8ba918bafb40a44af216ba2c1b8287  $ASSET_DIR/vulcan-launcher.apk" | sha256sum -c -
	# 把 adbkey.pub 注入两条越狱链 payload，并刷新 manifest（等效 prepare-package.py）
	python3 - "$ASSET_DIR" <<'PYEOF'
import hashlib, sys
from pathlib import Path
dst = Path(sys.argv[1])
pub = (dst / "adbkey.pub").read_text(encoding="utf-8").strip()
assert pub and " " in pub, "adbkey.pub format invalid"
for chain in ("www", "www-fw73"):
    payload = dst / chain / "root_adb_payload.js"
    s = payload.read_text(encoding="utf-8")
    token = 'adbPubKey: "'
    i = s.rfind(token)
    assert i >= 0, f"adbPubKey not found in {chain}"
    i += len(token)
    j = s.find('"', i)
    assert j > i, f"adbPubKey unterminated in {chain}"
    payload.write_bytes((s[:i] + pub + s[j:]).replace("\r\n", "\n").encode("utf-8"))
    print(f"injected adbPubKey into {chain}/root_adb_payload.js")
names = ["info.json.jwt", "info.json.jwt.fw73", "leaf_key.pem", "pspp_server.py", "server.pem"] + \
    [f"{c}/{n}" for c in ("www", "www-fw73")
     for n in ("index.html", "v8prim.js", "root_adb_payload.js", "root_adb.js", "root_ui.js")]
lines = [f"{hashlib.sha256((dst / n).read_bytes()).hexdigest()}  {n}" for n in names]
(dst / "manifest.sha256").write_bytes(("\n".join(lines) + "\n").encode("utf-8"))
print("manifest.sha256 refreshed")
PYEOF
	echo "psportal plugin staged with assets"
) || exit 1

UPDATE_PACKAGE "vnt" "lmq8267/luci-app-vnt" "main"

UPDATE_PACKAGE "diskman" "sbwml/luci-app-diskman" "main"
UPDATE_PACKAGE "mosdns" "sbwml/luci-app-mosdns" "v5" "" "v2dat"
UPDATE_PACKAGE "openlist2" "sbwml/luci-app-openlist2" "main"
UPDATE_PACKAGE "qbittorrent" "sbwml/luci-app-qbittorrent" "master" "" "qt6base qt6tools rblibtorrent"
UPDATE_PACKAGE "quickfile" "sbwml/luci-app-quickfile" "main"

UPDATE_PACKAGE "ddns-go" "sirpdboy/luci-app-ddns-go" "main"
UPDATE_PACKAGE "netspeedtest" "sirpdboy/netspeedtest" "main" "" "homebox ookla-speedtest"
UPDATE_PACKAGE "netwizard" "sirpdboy/luci-app-netwizard" "main"
UPDATE_PACKAGE "partexp" "sirpdboy/luci-app-partexp" "main"
UPDATE_PACKAGE "timecontrol" "sirpdboy/luci-app-timecontrol" "main"

UPDATE_PACKAGE "natmapt" "muink/openwrt-natmapt" "master"
UPDATE_PACKAGE "stuntman" "muink/openwrt-stuntman" "master"
UPDATE_PACKAGE "luci-app-natmapt" "muink/luci-app-natmapt" "master"

UPDATE_PACKAGE "airpi3000m-fancontrol" "LianXia233/luci-app-airpi3000m-fancontrol" "main"
UPDATE_PACKAGE "chfs" "LianXia233/luci-app-chfs" "main"
UPDATE_PACKAGE "fm350" "LianXia233/luci-app-fm350" "main"
UPDATE_PACKAGE "h5000m-netmode" "LianXia233/luci-app-h5000m-netmode" "main"
UPDATE_PACKAGE "mt5700" "LianXia233/luci-app-mt5700" "main"
UPDATE_PACKAGE "mt5700m" "LianXia233/luci-app-mt5700m" "main"
UPDATE_PACKAGE "netmonitor" "LianXia233/luci-app-netmonitor" "main"
UPDATE_PACKAGE "qmodem-generic" "LianXia233/luci-app-qmodem-generic" "main"

#更新软件包版本
UPDATE_VERSION() {
	local PKG_NAME=$1
	local PKG_MARK=${2:-false}
	local PKG_FILES=$(find ./package/ ./feeds/packages/ -maxdepth 3 -type f -wholename "*/$PKG_NAME/Makefile")

	if [ -z "$PKG_FILES" ]; then
		echo "$PKG_NAME not found!"
		return
	fi

	echo -e "\n$PKG_NAME version update has started!"

	for PKG_FILE in $PKG_FILES; do
		local PKG_REPO=$(grep -Po "PKG_SOURCE_URL:=https://.*github.com/\K[^/]+/[^/]+(?=.*)" $PKG_FILE)
		local PKG_TAG=$(curl -sL "https://api.github.com/repos/$PKG_REPO/releases" | jq -r "map(select(.prerelease == $PKG_MARK)) | first | .tag_name")

		local OLD_VER=$(grep -Po "PKG_VERSION:=\K.*" "$PKG_FILE")
		local OLD_URL=$(grep -Po "PKG_SOURCE_URL:=\K.*" "$PKG_FILE")
		local OLD_FILE=$(grep -Po "PKG_SOURCE:=\K.*" "$PKG_FILE")
		local OLD_HASH=$(grep -Po "PKG_HASH:=\K.*" "$PKG_FILE")

		local PKG_URL=$([[ "$OLD_URL" == *"releases"* ]] && echo "${OLD_URL%/}/$OLD_FILE" || echo "${OLD_URL%/}")

		local NEW_VER=$(echo $PKG_TAG | sed -E 's/[^0-9]+/\./g; s/^\.|\.$//g')
		local NEW_URL=$(echo $PKG_URL | sed "s/\$(PKG_VERSION)/$NEW_VER/g; s/\$(PKG_NAME)/$PKG_NAME/g")
		local NEW_HASH=$(curl -sL "$NEW_URL" | sha256sum | cut -d ' ' -f 1)

		echo "old version: $OLD_VER $OLD_HASH"
		echo "new version: $NEW_VER $NEW_HASH"

		if [[ "$NEW_VER" =~ ^[0-9].* ]] && dpkg --compare-versions "$OLD_VER" lt "$NEW_VER"; then
			sed -i "s/PKG_VERSION:=.*/PKG_VERSION:=$NEW_VER/g" "$PKG_FILE"
			sed -i "s/PKG_HASH:=.*/PKG_HASH:=$NEW_HASH/g" "$PKG_FILE"
			echo "$PKG_FILE version has been updated!"
		else
			echo "$PKG_FILE version is already the latest!"
		fi
	done
}

#UPDATE_VERSION "软件包名" "测试版，true，可选，默认为否"
#UPDATE_VERSION "sing-box"



#引入私有扩展脚本
if [ -f "$GITHUB_WORKSPACE/Scripts/PRIVATE.sh" ]; then
	source "$GITHUB_WORKSPACE/Scripts/PRIVATE.sh"
fi




