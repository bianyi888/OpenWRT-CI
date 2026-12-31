# SPDX-License-Identifier: MIT

include $(TOPDIR)/rules.mk

PKG_NAME:=homelab-os
PKG_VERSION:=1.0.0
PKG_RELEASE:=1
PKG_LICENSE:=MIT

include $(INCLUDE_DIR)/package.mk

define Package/homelab-os
  SECTION:=admin
  CATEGORY:=Administration
  TITLE:=HomeLab OS Gateway Console
  URL:=https://github.com/imetn/homelab-os
  DEPENDS:=@aarch64 +curl +flock +jsonfilter +nftables-json +coreutils-sha256sum
endef

define Package/homelab-os/description
  HomeLab OS ARM64 agent, guardian, and web UI.
endef

define Build/Prepare
endef

define Build/Compile
endef

define Package/homelab-os/install
	$(INSTALL_DIR) $(1)/usr/local/bin $(1)/usr/libexec $(1)/etc/init.d
	$(INSTALL_BIN) ./payload/homelab-agent $(1)/usr/local/bin/homelab-agent
	ln -s homelab-agent $(1)/usr/local/bin/homelab-guard
	$(INSTALL_BIN) ./files/homelab-os-ready $(1)/usr/libexec/homelab-os-ready
	$(INSTALL_BIN) ./payload/homelab-agent.init $(1)/etc/init.d/homelab-agent
	$(INSTALL_BIN) ./payload/homelab-guardian.init $(1)/etc/init.d/homelab-guardian
	$(INSTALL_DIR) $(1)/usr/share/homelab-os/www
	$(CP) ./payload/dist/. $(1)/usr/share/homelab-os/www/
	$(INSTALL_DATA) ./payload/site.example.json ./payload/LICENSE $(1)/usr/share/homelab-os/
	$(INSTALL_DIR) $(1)/lib/upgrade/keep.d
	$(INSTALL_DATA) ./files/homelab-os.keep $(1)/lib/upgrade/keep.d/homelab-os
endef

$(eval $(call BuildPackage,homelab-os))
