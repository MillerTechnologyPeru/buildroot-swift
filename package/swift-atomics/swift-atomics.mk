################################################################################
#
# swift-atomics
#
################################################################################

SWIFT_ATOMICS_VERSION = 1.3.1
SWIFT_ATOMICS_SITE = $(call github,apple,swift-atomics,$(SWIFT_ATOMICS_VERSION))
SWIFT_ATOMICS_LICENSE = Apache-2.0
SWIFT_ATOMICS_LICENSE_FILES = LICENSE.txt

SWIFT_ATOMICS_LIBRARIES = Atomics

# Atomics is built without library evolution, so whatever imports it imports
# _AtomicsShims as well.
SWIFT_ATOMICS_INSTALL_FROM_BUILDDIR = YES
SWIFT_ATOMICS_C_MODULE_DIRS = _AtomicsShims:Sources/_AtomicsShims/include

$(eval $(swift-cmake-package))
