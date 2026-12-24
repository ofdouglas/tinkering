TARGET := moteus
BUILD_DIR := build

THIRD_PARTY := ../../../third_party
DEVICE_DIR := $(THIRD_PARTY)/cmsis-device-g4
CMSIS_CORE_DIR := $(THIRD_PARTY)/CMSIS_6/CMSIS/Core

TOOLCHAIN_PREFIX ?= arm-none-eabi-
CC := $(TOOLCHAIN_PREFIX)gcc
OBJCOPY := $(TOOLCHAIN_PREFIX)objcopy
SIZE := $(TOOLCHAIN_PREFIX)size

CPU_FLAGS := -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard
CPPFLAGS := \
	-DSTM32G474xx \
	-I$(DEVICE_DIR)/Include \
	-I$(CMSIS_CORE_DIR)/Include
CFLAGS := $(CPU_FLAGS) -std=c11 -Og -g3 \
	-ffunction-sections -fdata-sections \
	-Wall -Wextra
ASFLAGS := $(CPU_FLAGS) $(CPPFLAGS) -x assembler-with-cpp
LDFLAGS := $(CPU_FLAGS) -TSTM32G474RETX_FLASH.ld \
	--specs=nano.specs --specs=nosys.specs \
	-Wl,-Map=$(BUILD_DIR)/$(TARGET).map \
	-Wl,--gc-sections

OBJECTS := \
	$(BUILD_DIR)/main.o \
	$(BUILD_DIR)/system_stm32g4xx.o \
	$(BUILD_DIR)/startup_stm32g474xx.o
DEPS := $(OBJECTS:.o=.d)

.PHONY: all clean size

all: $(BUILD_DIR)/$(TARGET).elf $(BUILD_DIR)/$(TARGET).bin $(BUILD_DIR)/$(TARGET).hex size

$(BUILD_DIR)/$(TARGET).elf: $(OBJECTS) STM32G474RETX_FLASH.ld
	$(CC) $(OBJECTS) $(LDFLAGS) -o $@

$(BUILD_DIR)/$(TARGET).bin: $(BUILD_DIR)/$(TARGET).elf
	$(OBJCOPY) -O binary $< $@

$(BUILD_DIR)/$(TARGET).hex: $(BUILD_DIR)/$(TARGET).elf
	$(OBJCOPY) -O ihex $< $@

$(BUILD_DIR)/main.o: main.c
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) -MMD -MP -c $< -o $@

$(BUILD_DIR)/system_stm32g4xx.o: $(DEVICE_DIR)/Source/Templates/system_stm32g4xx.c
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) -MMD -MP -c $< -o $@

$(BUILD_DIR)/startup_stm32g474xx.o: $(DEVICE_DIR)/Source/Templates/gcc/startup_stm32g474xx.s
	@mkdir -p $(dir $@)
	$(CC) $(ASFLAGS) -MMD -MP -c $< -o $@

size: $(BUILD_DIR)/$(TARGET).elf
	$(SIZE) --format=berkeley $<

clean:
	rm -rf $(BUILD_DIR)

-include $(DEPS)
