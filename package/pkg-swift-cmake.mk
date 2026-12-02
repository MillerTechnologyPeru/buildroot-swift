################################################################################
# Swift CMake package infrastructure
#
# For Swift projects built with CMake: the Swift compiler for the Swift
# sources, the Swift toolchain's clang for any C and assembly sources, all
# aimed at the target. Buildroot's own cmake-package would hand the project
# its CMake toolchain file, and with it the GCC cross compiler, which cannot
# build the C modules Swift imports.
#
# Libraries install as Swift's own do: the shared library in the resource
# directory's platform directory (usr/lib/swift/linux) and the modules in its
# architecture directory, where the compiler finds them without being told.
# On the target the libraries go to /usr/lib, which the loader searches.
#
# A package may set:
#
#   <PKG>_CONF_OPTS       extra CMake options
#   <PKG>_CONF_ENV        extra environment for the configure step
#   <PKG>_SWIFT_FLAGS     extra Swift compiler flags
#   <PKG>_C_FLAGS         extra C compiler flags
#   <PKG>_C_MODULES       C modules the project stages in the resource
#                         directory (usr/lib/swift/<name>); the copies staged
#                         by an earlier build are removed before configuring
#                         and before building, or the compiler sees each
#                         module defined twice, once from the source tree and
#                         once from staging
#   <PKG>_LIBRARIES       the shared libraries to install on the target, by
#                         name: Foo for libFoo.so
#   <PKG>_EXECUTABLES     the executables to install on the target, from
#                         usr/bin
#   <PKG>_INSTALL_FROM_BUILDDIR
#                         YES to stage the libraries and modules straight from
#                         the build directory instead of with the project's
#                         install rules, for projects (Apple's) whose rules
#                         put modules in directories named for the build
#                         machine's triple, or that have none
#   <PKG>_C_MODULE_DIRS   with <PKG>_INSTALL_FROM_BUILDDIR, the C modules to
#                         stage, as <name>:<directory in the source tree>; the
#                         directory, with its module map, is copied to
#                         usr/lib/swift/<name>, where Clang finds the module
#   <PKG>_CMAKE_PACKAGE   with <PKG>_INSTALL_FROM_BUILDDIR, the name of the
#                         CMake package to stage a configuration for
#                         (usr/lib/cmake/<name>/<name>Config.cmake), so that
#                         other projects' find_package() finds the installed
#                         libraries rather than fetching their own
#   <PKG>_CMAKE_TARGETS   the targets that configuration defines, as
#                         <target>=<library>, e.g. SwiftSystem::SystemPackage=System
#                         for libSystem.so; it gives no include directories,
#                         as the modules are in the resource directory
#
# and, as with the other infrastructures, any of <PKG>_CONFIGURE_CMDS,
# <PKG>_BUILD_CMDS, <PKG>_INSTALL_STAGING_CMDS or <PKG>_INSTALL_TARGET_CMDS to
# replace that step. The default staging install is the project's own
# (cmake --install).
#
################################################################################

# The flags for C sources: the Swift toolchain's clang, aimed at the target,
# with the sysroot's headers and the cross GCC's runtime objects.
SWIFT_CMAKE_C_FLAGS = \
	-w -fuse-ld=lld -target $(SWIFT_TARGET_NAME) --sysroot=$(STAGING_DIR) \
	$(SWIFT_EXTRA_FLAGS) -I$(STAGING_DIR)/usr/include \
	-B$(STAGING_DIR)/usr/lib \
	-B$(HOST_DIR)/lib/gcc/$(GNU_TARGET_NAME)/$(call qstrip,$(BR2_GCC_VERSION)) \
	-L$(HOST_DIR)/lib/gcc/$(GNU_TARGET_NAME)/$(call qstrip,$(BR2_GCC_VERSION))

# The two halves of a <PKG>_CMAKE_TARGETS entry, <target>=<library>.
swift-cmake-target-name = $(firstword $(subst =, ,$(1)))
swift-cmake-target-library = $(lastword $(subst =, ,$(1)))

################################################################################
# inner-swift-cmake-package -- defines how the configuration, compilation and
# installation of a Swift CMake package should be done, and calls the generic
# package infrastructure to generate the make targets
#
#  argument 1 is the lowercase package name
#  argument 2 is the uppercase package name
#  argument 3 is the uppercase package name, without the HOST_ prefix
#  argument 4 is the type (target only)
################################################################################

define inner-swift-cmake-package

$(2)_SUPPORTS_IN_SOURCE_BUILD = NO
$(2)_BUILDDIR = $$($(2)_SRCDIR)/buildroot-build
$(2)_INSTALL_STAGING ?= YES

$(2)_DEPENDENCIES += host-cmake host-ninja host-pkgconf swift

$(2)_C_MODULES += \
	$$(foreach module,$$($(2)_C_MODULE_DIRS),$$(firstword $$(subst :, ,$$(module))))

# -no-toolchain-stdlib-rpath: the driver would otherwise give every library
# and executable a run path to the staging tree's Swift libraries. On the
# target they are in /usr/lib, which the loader searches anyway.
$(2)_SWIFT_CMAKE_SWIFT_FLAGS = \
	$$(call qstrip,$$(SWIFTC_FLAGS)) \
	-no-toolchain-stdlib-rpath \
	$$($(2)_SWIFT_FLAGS)

#
# Configure step. Only define it if not already defined by the package .mk
# file.
#
# SWIFT_SYSTEM_NAME and SWIFT_SYSTEM_ARCH name the resource directory's
# platform and architecture directories, which a project would otherwise take
# from the machine doing the build.
#
# CMAKE_Swift_COMPILER_TARGET gives CMake the target's triple, which names the
# modules where CMake writes them as <module>.swiftmodule/<triple>.swiftmodule
# (policy CMP0195, from CMake 4.1, which projects requiring up to 4.1 or later
# turn on): CMake otherwise takes the compiler's default triple, the build
# machine's, and the target's compiler finds no module for itself.
#
ifndef $(2)_CONFIGURE_CMDS
define $(2)_CONFIGURE_CMDS
	$$(foreach module,$$($(2)_C_MODULES),\
		rm -rf $$(STAGING_DIR)/usr/lib/swift/$$(module)$$(sep))
	rm -f $$($(2)_BUILDDIR)/CMakeCache.txt
	PATH=$$(BR_PATH):$$(SWIFT_NATIVE_PATH) \
	$$($(2)_CONF_ENV) \
	$$(BR2_CMAKE) -S $$($(2)_SRCDIR) -B $$($(2)_BUILDDIR) -G Ninja \
		-DCMAKE_INSTALL_PREFIX=/usr \
		-DCMAKE_BUILD_TYPE=$$(if $$(BR2_ENABLE_RUNTIME_DEBUG),Debug,Release) \
		-DCMAKE_SYSTEM_NAME=Linux \
		-DCMAKE_SYSTEM_PROCESSOR=$$(SWIFT_CMAKE_PROCESSOR) \
		-DCMAKE_C_COMPILER=$$(SWIFT_NATIVE_PATH)/clang \
		-DCMAKE_C_FLAGS="$$(SWIFT_CMAKE_C_FLAGS) $$($(2)_C_FLAGS)" \
		-DCMAKE_C_LINK_FLAGS="-target $$(SWIFT_TARGET_NAME) --sysroot=$$(STAGING_DIR)" \
		-DCMAKE_ASM_COMPILER=$$(SWIFT_NATIVE_PATH)/clang \
		-DCMAKE_ASM_FLAGS="-target $$(SWIFT_TARGET_NAME) --sysroot=$$(STAGING_DIR) $$(SWIFT_EXTRA_FLAGS)" \
		-DCMAKE_Swift_COMPILER=$$(SWIFT_NATIVE_PATH)/swiftc \
		-DCMAKE_Swift_FLAGS="$$($(2)_SWIFT_CMAKE_SWIFT_FLAGS)" \
		-DCMAKE_Swift_COMPILER_TARGET=$$(SWIFT_TARGET_NAME) \
		-DCMAKE_Swift_FLAGS_DEBUG="" \
		-DCMAKE_Swift_FLAGS_RELEASE="" \
		-DCMAKE_Swift_FLAGS_RELWITHDEBINFO="" \
		-DCMAKE_FIND_ROOT_PATH=$$(STAGING_DIR) \
		-DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER \
		-DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY \
		-DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY \
		-DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY \
		-DPKG_CONFIG_EXECUTABLE=$$(PKG_CONFIG_HOST_BINARY) \
		-DSWIFT_SYSTEM_NAME=$$(SWIFT_LIB_SUBDIR) \
		-DSWIFT_SYSTEM_ARCH=$$(SWIFT_TARGET_ARCH) \
		-DBUILD_SHARED_LIBS=ON \
		-DBUILD_TESTING=OFF \
		$$($(2)_CONF_OPTS)
endef
endif

#
# Build step. Only define it if not already defined by the package .mk file.
#
ifndef $(2)_BUILD_CMDS
define $(2)_BUILD_CMDS
	$$(foreach module,$$($(2)_C_MODULES),\
		rm -rf $$(STAGING_DIR)/usr/lib/swift/$$(module)$$(sep))
	PATH=$$(BR_PATH):$$(SWIFT_NATIVE_PATH) \
	$$(BR2_CMAKE) --build $$($(2)_BUILDDIR) -j $$(PARALLEL_JOBS)
endef
endif

#
# Staging installation step: the project's own install rules. Only define it
# if not already defined by the package .mk file.
#
ifndef $(2)_INSTALL_STAGING_CMDS
ifeq ($$($(2)_INSTALL_FROM_BUILDDIR),YES)
# Modules are copied as the build wrote them: a file, or a directory of
# triples (CMP0195), replacing either kind staged before.
define $(2)_INSTALL_STAGING_CMDS
	mkdir -p $$(STAGING_DIR)/usr/lib/swift/$$(SWIFT_LIB_SUBDIR)/$$(SWIFT_TARGET_ARCH)
	find $$($(2)_BUILDDIR) \( -name '*.so' -o -name '*.a' \) -type f \
		-exec cp -f {} $$(STAGING_DIR)/usr/lib/swift/$$(SWIFT_LIB_SUBDIR)/ \;
	for module in $$$$(find $$($(2)_BUILDDIR) -name '*.swiftmodule' -type d -prune) \
		$$$$(find $$($(2)_BUILDDIR) \( -name '*.swiftmodule' -o -name '*.swiftdoc' \
			-o -name '*.swiftinterface' \) -type f -not -path '*.swiftmodule/*'); do \
		rm -rf $$(STAGING_DIR)/usr/lib/swift/$$(SWIFT_LIB_SUBDIR)/$$(SWIFT_TARGET_ARCH)/$$$$(basename $$$$module); \
		cp -rf $$$$module $$(STAGING_DIR)/usr/lib/swift/$$(SWIFT_LIB_SUBDIR)/$$(SWIFT_TARGET_ARCH)/; \
	done
	$$(foreach module,$$($(2)_C_MODULE_DIRS),\
		mkdir -p $$(STAGING_DIR)/usr/lib/swift/$$(firstword $$(subst :, ,$$(module)))$$(sep)\
		cp -rf $$($(2)_SRCDIR)/$$(lastword $$(subst :, ,$$(module)))/. \
			$$(STAGING_DIR)/usr/lib/swift/$$(firstword $$(subst :, ,$$(module)))/$$(sep)\
		rm -f $$(STAGING_DIR)/usr/lib/swift/$$(firstword $$(subst :, ,$$(module)))/CMakeLists.txt$$(sep))
	$$(if $$($(2)_CMAKE_PACKAGE),\
		mkdir -p $$(STAGING_DIR)/usr/lib/cmake/$$($(2)_CMAKE_PACKAGE)$$(sep)\
		printf '# The installed libraries for find_package(); the modules are in\n# the Swift resource directory.\n' \
			> $$(STAGING_DIR)/usr/lib/cmake/$$($(2)_CMAKE_PACKAGE)/$$($(2)_CMAKE_PACKAGE)Config.cmake$$(sep)\
		$$(foreach target,$$($(2)_CMAKE_TARGETS),\
			printf 'if(NOT TARGET %s)\n  add_library(%s SHARED IMPORTED)\n  set_target_properties(%s PROPERTIES\n    IMPORTED_LOCATION "$$$${CMAKE_CURRENT_LIST_DIR}/../../swift/%s/lib%s.so")\nendif()\n' \
				$$(call swift-cmake-target-name,$$(target)) \
				$$(call swift-cmake-target-name,$$(target)) \
				$$(call swift-cmake-target-name,$$(target)) \
				$$(SWIFT_LIB_SUBDIR) \
				$$(call swift-cmake-target-library,$$(target)) \
				>> $$(STAGING_DIR)/usr/lib/cmake/$$($(2)_CMAKE_PACKAGE)/$$($(2)_CMAKE_PACKAGE)Config.cmake$$(sep)))
endef
else
# A module staged by an earlier build is removed first: CMake writes a
# module as a file or as a directory of triples depending on its version
# (CMP0195), and cannot install one over the other.
define $(2)_INSTALL_STAGING_CMDS
	$$(foreach library,$$($(2)_LIBRARIES),\
		rm -rf $$(STAGING_DIR)/usr/lib/swift/$$(SWIFT_LIB_SUBDIR)/$$(SWIFT_TARGET_ARCH)/$$(library).swiftmodule$$(sep))
	DESTDIR=$$(STAGING_DIR) $$(BR2_CMAKE) --install $$($(2)_BUILDDIR)
endef
endif
endif

#
# Target installation step: the libraries and executables only, as modules
# and headers are for the compiler. Only define it if not already defined by
# the package .mk file.
#
ifndef $(2)_INSTALL_TARGET_CMDS
define $(2)_INSTALL_TARGET_CMDS
	$$(foreach library,$$($(2)_LIBRARIES),\
		$$(INSTALL) -D -m 0755 \
			$$(STAGING_DIR)/usr/lib/swift/$$(SWIFT_LIB_SUBDIR)/lib$$(library).so \
			$$(TARGET_DIR)/usr/lib/lib$$(library).so$$(sep))
	$$(foreach executable,$$($(2)_EXECUTABLES),\
		$$(INSTALL) -D -m 0755 $$(STAGING_DIR)/usr/bin/$$(executable) \
			$$(TARGET_DIR)/usr/bin/$$(executable)$$(sep))
endef
endif

# Call the generic package infrastructure to generate the necessary make
# targets
$(call inner-generic-package,$(1),$(2),$(3),$(4))

endef # inner-swift-cmake-package

################################################################################
# swift-cmake-package -- the target generator macro for Swift CMake packages
################################################################################

swift-cmake-package = $(call inner-swift-cmake-package,$(pkgname),$(call UPPERCASE,$(pkgname)),$(call UPPERCASE,$(pkgname)),target)
