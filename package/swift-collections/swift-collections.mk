################################################################################
#
# swift-collections
#
################################################################################

SWIFT_COLLECTIONS_VERSION = 1.7.7
SWIFT_COLLECTIONS_SITE = $(call github,apple,swift-collections,$(SWIFT_COLLECTIONS_VERSION))
SWIFT_COLLECTIONS_LICENSE = Apache-2.0
SWIFT_COLLECTIONS_LICENSE_FILES = LICENSE.txt

# A library per module, as SwiftPM builds them: code imports DequeModule,
# OrderedCollections and the others by name.
SWIFT_COLLECTIONS_LIBRARIES = \
	Collections BasicContainers BitCollections DequeModule \
	HashTreeCollections HeapModule InternalCollectionsUtilities \
	OrderedCollections SpanPreview TrailingElementsModule _RopeModule

SWIFT_COLLECTIONS_INSTALL_FROM_BUILDDIR = YES

$(eval $(swift-cmake-package))
