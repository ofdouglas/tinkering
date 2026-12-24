TARGET := imx93
BUILD_DIR := build

THIRD_PARTY := ../../third_party
FIRMWARE_DIR := ../Firmware
DEVICE_DIR := $(THIRD_PARTY)/legacy-mcux-sdk/devices/MIMX9352
CMSIS_CORE_DIR := $(THIRD_PARTY)/CMSIS_6/CMSIS/Core/Include

LINKER_SCRIPT := imx93.ld

TOOLCHAIN_PREFIX ?= aarch64-none-elf-
CC := $(TOOLCHAIN_PREFIX)gcc
CXX := $(TOOLCHAIN_PREFIX)g++
OBJCOPY := $(TOOLCHAIN_PREFIX)objcopy
SIZE := $(TOOLCHAIN_PREFIX)size

CPU_FLAGS := -mcpu=cortex-a55
CPPFLAGS := \
	-I$(FIRMWARE_DIR) \
	-I$(DEVICE_DIR) \
	-I$(CMSIS_CORE_DIR)
CXXFLAGS := $(CPU_FLAGS) -std=c++17 -O0 -g3 \
	-fno-exceptions -fno-rtti \
	-ffunction-sections -fdata-sections \
	-Wall -Wextra
ASFLAGS := $(CPU_FLAGS) $(CPPFLAGS) -x assembler-with-cpp
LDFLAGS := $(CPU_FLAGS) -T$(LINKER_SCRIPT) \
	-Wl,-Map=$(BUILD_DIR)/$(TARGET).map \
	-Wl,--gc-sections \
	-ffreestanding -nostdlib

OBJECTS := \
	$(BUILD_DIR)/main.o $(BUILD_DIR)/startup.o
DEPS := $(OBJECTS:.o=.d)


.PHONY: all clean

all: $(BUILD_DIR)/$(TARGET).elf $(BUILD_DIR)/$(TARGET).bin $(BUILD_DIR)/$(TARGET).hex

$(BUILD_DIR)/$(TARGET).elf: $(OBJECTS) $(LINKER_SCRIPT)
	$(CXX) $(OBJECTS) $(LDFLAGS) -o $@

$(BUILD_DIR)/$(TARGET).bin: $(BUILD_DIR)/$(TARGET).elf
	$(OBJCOPY) -O binary $< $@

$(BUILD_DIR)/$(TARGET).hex: $(BUILD_DIR)/$(TARGET).elf
	$(OBJCOPY) -O ihex $< $@

$(BUILD_DIR)/main.o: main.cpp
	@mkdir -p $(dir $@)
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) -MMD -MP -c $< -o $@

$(BUILD_DIR)/startup.o: startup.S
	@mkdir -p $(dir $@)
	$(CC) $(ASFLAGS) -MMD -MP -c $< -o $@

clean:
	rm -rf $(BUILD_DIR)

-include $(DEPS)
