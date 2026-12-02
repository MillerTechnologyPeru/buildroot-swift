################################################################################
#
# fhirmodels
#
################################################################################

FHIRMODELS_VERSION = 0.9.4
FHIRMODELS_SITE = $(call github,apple,FHIRModels,$(FHIRMODELS_VERSION))
FHIRMODELS_LICENSE = Apache-2.0
FHIRMODELS_LICENSE_FILES = LICENSE

# Built with the CMake build 0001-*.patch adds: FMCore once, and each chosen
# FHIR release's models against it.
FHIRMODELS_RELEASES = DSTU2 STU3 R4 R4B R5 Build

FHIRMODELS_LIBRARIES = FMCore \
	$(foreach release,$(FHIRMODELS_RELEASES),\
		$(if $(BR2_PACKAGE_FHIRMODELS_$(call UPPERCASE,$(release))),Models$(release)))

FHIRMODELS_CONF_OPTS = \
	$(foreach release,$(FHIRMODELS_RELEASES),\
		-DFHIRMODELS_BUILD_$(release)=$(if $(BR2_PACKAGE_FHIRMODELS_$(call UPPERCASE,$(release))),ON,OFF))

FHIRMODELS_INSTALL_FROM_BUILDDIR = YES

$(eval $(swift-cmake-package))
