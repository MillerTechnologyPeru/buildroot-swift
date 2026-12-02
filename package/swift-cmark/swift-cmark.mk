################################################################################
#
# swift-cmark
#
################################################################################

SWIFT_CMARK_VERSION = 0.9.0
SWIFT_CMARK_SITE = $(call github,swiftlang,swift-cmark,$(SWIFT_CMARK_VERSION))
SWIFT_CMARK_LICENSE = BSD-2-Clause, MIT
SWIFT_CMARK_LICENSE_FILES = COPYING

# A C project, built like the Swift ones' C with the Swift toolchain's clang,
# and installed by its own rules: the libraries in /usr/lib, the headers and
# their module maps (the cmark_gfm and cmark_gfm_extensions modules) in
# /usr/include/cmark_gfm and /usr/include/cmark_gfm_extensions, and the
# package configuration in /usr/lib/cmake.
SWIFT_CMARK_CONF_OPTS = -DCMARK_THREADING=ON

define SWIFT_CMARK_INSTALL_TARGET_CMDS
	cp -a $(STAGING_DIR)/usr/lib/libcmark-gfm.so* \
		$(STAGING_DIR)/usr/lib/libcmark-gfm-extensions.so* \
		$(TARGET_DIR)/usr/lib/
endef

$(eval $(swift-cmake-package))
