################################################################################
#
# swift-asn1
#
################################################################################

SWIFT_ASN1_VERSION = 1.7.6
SWIFT_ASN1_SITE = $(call github,apple,swift-asn1,$(SWIFT_ASN1_VERSION))
SWIFT_ASN1_LICENSE = Apache-2.0
SWIFT_ASN1_LICENSE_FILES = LICENSE.txt
# Foundation and Dispatch, which the project links by name: their libraries
# and modules are in the resource directory.
SWIFT_ASN1_DEPENDENCIES = swift-foundation

SWIFT_ASN1_LIBRARIES = SwiftASN1

SWIFT_ASN1_INSTALL_FROM_BUILDDIR = YES

# For the CMake projects that link it (swift-crypto, swift-certificates).
SWIFT_ASN1_CMAKE_PACKAGE = SwiftASN1
SWIFT_ASN1_CMAKE_TARGETS = SwiftASN1=SwiftASN1

$(eval $(swift-cmake-package))
