################################################################################
#
# swift-system
#
################################################################################

SWIFT_SYSTEM_VERSION = 1.9.1
SWIFT_SYSTEM_SITE = $(call github,apple,swift-system,$(SWIFT_SYSTEM_VERSION))
SWIFT_SYSTEM_LICENSE = Apache-2.0
SWIFT_SYSTEM_LICENSE_FILES = LICENSE.txt

# The module is System, in libSystem, as on Apple's platforms (0001-*.patch).
SWIFT_SYSTEM_LIBRARIES = System

# System is built without library evolution, so whatever imports it imports
# its C modules as well.
SWIFT_SYSTEM_INSTALL_FROM_BUILDDIR = YES
SWIFT_SYSTEM_C_MODULE_DIRS = \
	CSystem:Sources/CSystem/include \
	CSystemStatFS:Sources/CSystemStatFS

# For the CMake projects that link it, by the target name the project's own
# configuration gives it.
SWIFT_SYSTEM_CMAKE_PACKAGE = SwiftSystem
SWIFT_SYSTEM_CMAKE_TARGETS = SwiftSystem::SystemPackage=System

$(eval $(swift-cmake-package))
