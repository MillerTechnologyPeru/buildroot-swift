################################################################################
#
# swift-argument-parser
#
################################################################################

SWIFT_ARGUMENT_PARSER_VERSION = 1.8.2
SWIFT_ARGUMENT_PARSER_SITE = $(call github,apple,swift-argument-parser,$(SWIFT_ARGUMENT_PARSER_VERSION))
SWIFT_ARGUMENT_PARSER_LICENSE = Apache-2.0
SWIFT_ARGUMENT_PARSER_LICENSE_FILES = LICENSE.txt
# Foundation, which ArgumentParser links by name: its library and module are
# in the resource directory.
SWIFT_ARGUMENT_PARSER_DEPENDENCIES = swift-foundation

# ArgumentParserToolInfo is a static library, inside libArgumentParser.
SWIFT_ARGUMENT_PARSER_LIBRARIES = ArgumentParser

SWIFT_ARGUMENT_PARSER_CONF_OPTS = -DBUILD_EXAMPLES=OFF

SWIFT_ARGUMENT_PARSER_INSTALL_FROM_BUILDDIR = YES

# For the CMake projects that link it (swift-markdown).
SWIFT_ARGUMENT_PARSER_CMAKE_PACKAGE = ArgumentParser
SWIFT_ARGUMENT_PARSER_CMAKE_TARGETS = ArgumentParser=ArgumentParser

$(eval $(swift-cmake-package))
