# Discover testable modules from <module>/module.mk.
# Each module.mk sets <module>_SRCS and <module>_TEST.
# Paths in those variables are relative to Firmware/.

ifndef FIRMWARE_ROOT
$(error FIRMWARE_ROOT must be set before including mk/modules.mk)
endif

# Link in host unit tests instead of platform logging/clock sources.
HOST_TEST_SUPPORT_SRCS := hal/mock_clocks.cpp logging/mock_log.cpp

MODULE_MK_FILES := $(sort $(wildcard $(FIRMWARE_ROOT)/*/module.mk))
include $(MODULE_MK_FILES)

MODULES := $(patsubst $(FIRMWARE_ROOT)/%/module.mk,%,$(MODULE_MK_FILES))
