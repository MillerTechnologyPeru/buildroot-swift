################################################################################
#
# swift-subprocess
#
################################################################################

SWIFT_SUBPROCESS_VERSION = 1.0.2
SWIFT_SUBPROCESS_SITE = $(call github,swiftlang,swift-subprocess,$(SWIFT_SUBPROCESS_VERSION))
SWIFT_SUBPROCESS_LICENSE = Apache-2.0
SWIFT_SUBPROCESS_LICENSE_FILES = LICENSE.txt
SWIFT_SUBPROCESS_DEPENDENCIES = swift-foundation swift-system

SWIFT_SUBPROCESS_LIBRARIES = Subprocess

# swift-system is the installed one, which Subprocess imports as System;
# nothing is fetched.
SWIFT_SUBPROCESS_CONF_OPTS = -DSubprocess_VENDOR_DEPENDENCIES=OFF

# Subprocess is built without library evolution, so whatever imports it
# imports _SubprocessCShims as well.
SWIFT_SUBPROCESS_INSTALL_FROM_BUILDDIR = YES
SWIFT_SUBPROCESS_C_MODULE_DIRS = \
	_SubprocessCShims:Sources/_SubprocessCShims/include

$(eval $(swift-cmake-package))
