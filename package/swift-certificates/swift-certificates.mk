################################################################################
#
# swift-certificates
#
################################################################################

SWIFT_CERTIFICATES_VERSION = 1.21.2
SWIFT_CERTIFICATES_SITE = $(call github,apple,swift-certificates,$(SWIFT_CERTIFICATES_VERSION))
SWIFT_CERTIFICATES_LICENSE = Apache-2.0
SWIFT_CERTIFICATES_LICENSE_FILES = LICENSE.txt
SWIFT_CERTIFICATES_DEPENDENCIES = swift-foundation swift-asn1 swift-crypto

SWIFT_CERTIFICATES_LIBRARIES = X509 _CertificateInternals

SWIFT_CERTIFICATES_INSTALL_FROM_BUILDDIR = YES

$(eval $(swift-cmake-package))
