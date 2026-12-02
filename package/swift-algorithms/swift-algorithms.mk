################################################################################
#
# swift-algorithms
#
################################################################################

SWIFT_ALGORITHMS_VERSION = 1.2.1
SWIFT_ALGORITHMS_SITE = $(call github,apple,swift-algorithms,$(SWIFT_ALGORITHMS_VERSION))
SWIFT_ALGORITHMS_LICENSE = Apache-2.0
SWIFT_ALGORITHMS_LICENSE_FILES = LICENSE.txt
SWIFT_ALGORITHMS_DEPENDENCIES = swift-numerics

SWIFT_ALGORITHMS_LIBRARIES = Algorithms

# Built with the CMake build 0001-*.patch adds, against the installed
# swift-numerics: SwiftPM would build its own copy of RealModule into the
# library.
SWIFT_ALGORITHMS_INSTALL_FROM_BUILDDIR = YES

$(eval $(swift-cmake-package))
