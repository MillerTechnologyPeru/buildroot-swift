################################################################################
#
# swift-markdown
#
################################################################################

SWIFT_MARKDOWN_VERSION = 0.9.0
SWIFT_MARKDOWN_SITE = $(call github,swiftlang,swift-markdown,$(SWIFT_MARKDOWN_VERSION))
SWIFT_MARKDOWN_LICENSE = Apache-2.0
SWIFT_MARKDOWN_LICENSE_FILES = LICENSE.txt
SWIFT_MARKDOWN_DEPENDENCIES = swift-cmark swift-argument-parser

SWIFT_MARKDOWN_LIBRARIES = Markdown

# The installed swift-cmark and swift-argument-parser, which the project
# would otherwise fetch. swift-cmark puts its package configuration in
# /usr/lib/cmake itself, where find_package does not look, and gives its
# libraries no include directories once installed: the module maps are in
# their own header directories.
SWIFT_MARKDOWN_CONF_OPTS = -Dcmark-gfm_DIR=$(STAGING_DIR)/usr/lib/cmake
SWIFT_MARKDOWN_SWIFT_FLAGS = \
	-Xcc -I$(STAGING_DIR)/usr/include/cmark_gfm \
	-Xcc -I$(STAGING_DIR)/usr/include/cmark_gfm_extensions

# Markdown is built without library evolution, so whatever imports it
# imports CAtomic as well.
SWIFT_MARKDOWN_INSTALL_FROM_BUILDDIR = YES
SWIFT_MARKDOWN_C_MODULE_DIRS = CAtomic:Sources/CAtomic/include

$(eval $(swift-cmake-package))
