################################################################################
#
# swift-java-jni-core
#
################################################################################

SWIFT_JAVA_JNI_CORE_VERSION = 0.5.1
SWIFT_JAVA_JNI_CORE_SITE = $(call github,swiftlang,swift-java-jni-core,$(SWIFT_JAVA_JNI_CORE_VERSION))
SWIFT_JAVA_JNI_CORE_LICENSE = Apache-2.0
SWIFT_JAVA_JNI_CORE_LICENSE_FILES = LICENSE.txt

SWIFT_JAVA_JNI_CORE_LIBRARIES = SwiftJavaJNICore

# Built with the CMake build 0001-*.patch adds. SwiftJavaJNICore is built
# without library evolution, so whatever imports it imports CSwiftJavaJNI as
# well.
SWIFT_JAVA_JNI_CORE_INSTALL_FROM_BUILDDIR = YES
SWIFT_JAVA_JNI_CORE_C_MODULE_DIRS = \
	CSwiftJavaJNI:Sources/CSwiftJavaJNI/include

$(eval $(swift-cmake-package))
