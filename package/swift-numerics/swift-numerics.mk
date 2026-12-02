################################################################################
#
# swift-numerics
#
################################################################################

SWIFT_NUMERICS_VERSION = 1.1.1
SWIFT_NUMERICS_SITE = $(call github,apple,swift-numerics,$(SWIFT_NUMERICS_VERSION))
SWIFT_NUMERICS_LICENSE = Apache-2.0
SWIFT_NUMERICS_LICENSE_FILES = LICENSE.txt

SWIFT_NUMERICS_LIBRARIES = Numerics RealModule ComplexModule

# Numerics is built without library evolution, so whatever imports it
# imports _NumericsShims as well.
SWIFT_NUMERICS_INSTALL_FROM_BUILDDIR = YES
SWIFT_NUMERICS_C_MODULE_DIRS = _NumericsShims:Sources/_NumericsShims/include

$(eval $(swift-cmake-package))
