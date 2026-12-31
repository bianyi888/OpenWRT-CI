#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

#移除luci-app-attendedsysupgrade
find ./feeds/luci/collections/ -type f -name "Makefile" -exec sed -i "/attendedsysupgrade/d" {} +
#修改默认主题
find ./feeds/luci/collections/ -type f -name "Makefile" -exec sed -i "s/luci-theme-bootstrap/luci-theme-$WRT_THEME/g" {} +
# MaoFan registers itself first; set the Arthur default without replacing unrelated user themes.
if [[ "$WRT_THEME" == maofan || "$WRT_THEME" == lxinwrt ]]; then
	THEME_UCI_DIR="./package/luci-theme-$WRT_THEME/root/etc/uci-defaults"
	test -f "$THEME_UCI_DIR/30-luci-theme-$WRT_THEME" || exit 1
	{
		cat <<'EOF'
#!/bin/sh
case "$(uci -q get luci.main.mediaurlbase)" in
	""|/luci-static/bootstrap|/luci-static/aurora|/luci-static/vantage)
EOF
		printf '\t\tuci set luci.main.mediaurlbase=/luci-static/%s &&\n' "$WRT_THEME"
		cat <<'EOF'
		uci commit luci || exit 1
		;;
esac
exit 0
EOF
	} > "$THEME_UCI_DIR/90-arthur-theme-default" || exit 1
	chmod 0755 "$THEME_UCI_DIR/90-arthur-theme-default" || exit 1
	sh -n "$THEME_UCI_DIR/90-arthur-theme-default" || exit 1
fi

#可选主题仅注册，不覆盖 WRT_THEME 指定的默认主题
if [[ "$WRT_THEME" != "vantage" ]]; then
	VANTAGE_DEFAULTS="./package/luci-theme-vantage/luci-theme-vantage/root/etc/uci-defaults/30_luci-theme-vantage"
	if [ -f "$VANTAGE_DEFAULTS" ]; then
		sed -i 's@uci -q set luci.main.mediaurlbase=/luci-static/vantage@: # Preserve the configured default theme@' "$VANTAGE_DEFAULTS"
		sh -n "$VANTAGE_DEFAULTS"
	fi
fi
#修改immortalwrt.lan关联IP
find ./feeds/luci/modules/luci-mod-system/ -type f -name "flash.js" -exec sed -i "s/192\.168\.[0-9]*\.[0-9]*/$WRT_IP/g" {} +
#添加编译日期标识
find ./feeds/luci/modules/luci-mod-status/ -type f -name "10_system.js" -exec sed -i "s/(\(luciversion || ''\))/(\1) + (' \/ $WRT_MARK-$WRT_DATE')/g" {} +

#修改默认WIFI账号密码
WIFI_UC="./package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"
ROUTER_TOOL="./package/emortal/luci-app-router-tool/root/etc/config/router-tool"
for file in "$ROUTER_TOOL" "$WIFI_UC"; do
	[ -f "$file" ] && sed -i "s/ssid '.*'/ssid '$WRT_SSID'/g; s/key '.*'/key '$WRT_WORD'/g; s/ssid='.*'/ssid='$WRT_SSID'/g; s/key='.*'/key='$WRT_WORD'/g" "$file"
done

CFG_FILE="./package/base-files/files/bin/config_generate"
#修改默认IP地址
sed -i "s/192\.168\.[0-9]*\.[0-9]*/$WRT_IP/g" $CFG_FILE
#修改默认主机名
sed -i "s/hostname='.*'/hostname='$WRT_NAME'/g" $CFG_FILE

#配置文件修改
echo "CONFIG_PACKAGE_luci=y" >> ./.config
echo "CONFIG_LUCI_LANG_zh_Hans=y" >> ./.config
echo "CONFIG_PACKAGE_luci-theme-$WRT_THEME=y" >> ./.config
if [[ "$WRT_THEME" != maofan && "$WRT_THEME" != lxinwrt ]]; then
	echo "CONFIG_PACKAGE_luci-app-$WRT_THEME=y" >> ./.config
	echo "CONFIG_PACKAGE_luci-app-$WRT_THEME-config=y" >> ./.config
fi

#引入私有扩展配置
if [ -f "$GITHUB_WORKSPACE/Config/PRIVATE.txt" ]; then
	echo "Applying private configurations from PRIVATE.txt..."
	cat $GITHUB_WORKSPACE/Config/PRIVATE.txt >> ./.config
fi

#手动调整的插件
if [ -n "$WRT_PACKAGE" ]; then
	echo -e "$WRT_PACKAGE" >> ./.config
fi

#高通平台调整
DTS_PATH="./target/linux/qualcommax/dts/"
if [[ "${WRT_TARGET^^}" == *"QUALCOMMAX"* ]]; then
	#无WIFI配置调整Q6大小
	if [[ "$WRT_WIFI" == "WIFI-NO" ]]; then
		find $DTS_PATH -type f ! -iname '*nowifi*' -exec sed -i 's/ipq\(6018\|8074\).dtsi/ipq\1-nowifi.dtsi/g' {} +
		echo "qualcommax set up nowifi successfully!"
	fi
fi
