################################################################################
#
# swift-log
#
################################################################################

SWIFT_LOG_VERSION = 1.17.2
SWIFT_LOG_SITE = $(call github,apple,swift-log,$(SWIFT_LOG_VERSION))
SWIFT_LOG_LICENSE = Apache-2.0
SWIFT_LOG_LICENSE_FILES = LICENSE.txt

SWIFT_LOG_LIBRARIES = Logging InMemoryLogging

SWIFT_LOG_INSTALL_FROM_BUILDDIR = YES

$(eval $(swift-cmake-package))
