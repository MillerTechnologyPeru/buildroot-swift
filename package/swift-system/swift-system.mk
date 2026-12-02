################################################################################
#
# swift-system
#
################################################################################

SWIFT_SYSTEM_VERSION = 1.9.0
SWIFT_SYSTEM_SITE = $(call github,apple,swift-system,$(SWIFT_SYSTEM_VERSION))
SWIFT_SYSTEM_LICENSE = Apache-2.0
SWIFT_SYSTEM_LICENSE_FILES = LICENSE.txt

# The module is System, in libSystem, as on Apple's platforms (0001-*.patch).
SWIFT_SYSTEM_LIBRARIES = System

# Its C modules, which consumers need too: System is built without library
# evolution, so whatever imports it imports them as well.
SWIFT_SYSTEM_C_MODULES = CSystem CSystemStatFS

# The project's install rules put the module in a <module>.swiftmodule
# directory named for the build machine's triple, so the files are copied
# where the compiler looks: the library in the resource directory's platform
# directory, the module in its architecture directory and the C modules
# beside them, where Clang finds each as <name>/module.modulemap.
define SWIFT_SYSTEM_INSTALL_STAGING_CMDS
	$(INSTALL) -D -m 0755 $(SWIFT_SYSTEM_BUILDDIR)/lib/libSystem.so \
		$(STAGING_DIR)/usr/lib/swift/$(SWIFT_LIB_SUBDIR)/libSystem.so
	$(INSTALL) -D -m 0644 -t $(STAGING_DIR)/usr/lib/swift/$(SWIFT_LIB_SUBDIR)/$(SWIFT_TARGET_ARCH) \
		$(SWIFT_SYSTEM_BUILDDIR)/swift/System.swiftmodule \
		$(SWIFT_SYSTEM_BUILDDIR)/swift/System.swiftdoc
	$(INSTALL) -D -m 0644 -t $(STAGING_DIR)/usr/lib/swift/CSystem \
		$(SWIFT_SYSTEM_SRCDIR)/Sources/CSystem/include/*
	$(INSTALL) -D -m 0644 -t $(STAGING_DIR)/usr/lib/swift/CSystemStatFS \
		$(SWIFT_SYSTEM_SRCDIR)/Sources/CSystemStatFS/CSystemStatFS.h \
		$(SWIFT_SYSTEM_SRCDIR)/Sources/CSystemStatFS/module.modulemap
endef

$(eval $(swift-cmake-package))
