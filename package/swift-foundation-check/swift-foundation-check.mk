################################################################################
#
# swift-foundation-check
#
################################################################################

SWIFT_FOUNDATION_CHECK_VERSION = 0.1.0
SWIFT_FOUNDATION_CHECK_SITE = $(SWIFT_FOUNDATION_CHECK_PKGDIR)/src
SWIFT_FOUNDATION_CHECK_SITE_METHOD = local
SWIFT_FOUNDATION_CHECK_INSTALL_TARGET = YES
SWIFT_FOUNDATION_CHECK_DEPENDENCIES = swift swift-foundation
SWIFT_FOUNDATION_CHECK_EXECUTABLES = swift-foundation-check

$(eval $(swift-package))
