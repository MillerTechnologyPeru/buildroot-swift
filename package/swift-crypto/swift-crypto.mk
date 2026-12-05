################################################################################
#
# swift-crypto
#
################################################################################

# Perry links the installed copy (PERRY_SYSTEM_PACKAGES), so its manifest's
# version range does not apply; swift-certificates takes anything below 6.0.
SWIFT_CRYPTO_VERSION = 5.2.0
SWIFT_CRYPTO_SITE = $(call github,apple,swift-crypto,$(SWIFT_CRYPTO_VERSION))
SWIFT_CRYPTO_LICENSE = Apache-2.0
SWIFT_CRYPTO_LICENSE_FILES = LICENSE.txt
SWIFT_CRYPTO_DEPENDENCIES = swift-foundation swift-asn1

SWIFT_CRYPTO_LIBRARIES = Crypto CryptoExtras

# CryptoExtras was _CryptoExtras before 5.0, which swift-certificates and
# Perry still use: the module re-exports it (0003-*.patch), and -l_CryptoExtras
# is this linker script.
define SWIFT_CRYPTO_INSTALL_OLD_EXTRAS_NAME
	echo 'INPUT(libCryptoExtras.so)' \
		> $(STAGING_DIR)/usr/lib/swift/$(SWIFT_LIB_SUBDIR)/lib_CryptoExtras.so
endef
SWIFT_CRYPTO_POST_INSTALL_STAGING_HOOKS += SWIFT_CRYPTO_INSTALL_OLD_EXTRAS_NAME

# swift-crypto vendors and statically links BoringSSL, a C, C++ and assembly
# project, built with the Swift toolchain's clang like its C. BoringSSL picks
# its assembly from CMAKE_SYSTEM_PROCESSOR: x86_64 and aarch64 get theirs,
# every other architecture the portable C build (0001-*.patch).
SWIFT_CRYPTO_CXX_FLAGS = \
	$(SWIFT_CMAKE_C_FLAGS) \
	-I$(HOST_DIR)/$(GNU_TARGET_NAME)/include/c++/$(call qstrip,$(BR2_GCC_VERSION)) \
	-I$(HOST_DIR)/$(GNU_TARGET_NAME)/include/c++/$(call qstrip,$(BR2_GCC_VERSION))/$(GNU_TARGET_NAME)

SWIFT_CRYPTO_CONF_OPTS = \
	-DCMAKE_CXX_COMPILER=$(SWIFT_NATIVE_PATH)/clang++ \
	-DCMAKE_ASM_COMPILER=$(SWIFT_NATIVE_PATH)/clang \
	-DCMAKE_C_COMPILER_WORKS=ON \
	-DCMAKE_CXX_COMPILER_WORKS=ON \
	-DCMAKE_CXX_FLAGS="$(SWIFT_CRYPTO_CXX_FLAGS)" \
	-DCMAKE_CXX_LINK_FLAGS="-target $(SWIFT_TARGET_NAME) --sysroot=$(STAGING_DIR)" \
	-DCMAKE_ASM_FLAGS="-target $(SWIFT_TARGET_NAME) --sysroot=$(STAGING_DIR)"

# Crypto is built without library evolution, so whatever imports it imports
# its C modules as well.
SWIFT_CRYPTO_INSTALL_FROM_BUILDDIR = YES
SWIFT_CRYPTO_C_MODULE_DIRS = \
	CCryptoBoringSSL:Sources/CCryptoBoringSSL/include \
	CXKCP:Sources/CXKCP/include \
	CXKCPShims:Sources/CXKCPShims/include

# For the CMake projects that link it (swift-certificates).
SWIFT_CRYPTO_CMAKE_PACKAGE = SwiftCrypto
SWIFT_CRYPTO_CMAKE_TARGETS = Crypto=Crypto CryptoExtras=CryptoExtras \
	_CryptoExtras=CryptoExtras

$(eval $(swift-cmake-package))
