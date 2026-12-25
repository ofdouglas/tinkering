# Shared AVR firmware rules. Include from a project Makefile after setting:
#   AVR_ROOT, TARGET, MCU_PART, F_CPU, SRCS
# Optional: FREESTANDING=1, FUSES, BUILD_DIR, EXTRA_CFLAGS, EXTRA_LDFLAGS

ifndef AVR_ROOT
$(error AVR_ROOT must be set before including mk/avr.mk)
endif
ifndef TARGET
$(error TARGET must be set before including mk/avr.mk)
endif
ifndef MCU_PART
$(error MCU_PART must be set before including mk/avr.mk)
endif
ifndef F_CPU
$(error F_CPU must be set before including mk/avr.mk)
endif
ifndef SRCS
$(error SRCS must be set before including mk/avr.mk)
endif

BUILD_DIR ?= build

MPLABX_ROOT ?= /opt/microchip/mplabx/v6.35
PROGRAMMER ?= PPK5
PROGRAM_IFACE ?= ISP
MDB_INTERFACE ?= dw
MDB_HWTOOL ?= PICkit5
MDB_DEVICE ?= $(shell echo $(MCU_PART) | tr a-z A-Z)

RPI_HOST ?= "pi-dev"
RPI_AVRDUDE_CONNECT = "avrdude -p attiny2313a -c linuxspi -P /dev/spidev0.0:/dev/gpiochip0:25 -b 125000 -v"
RPI_AVRDUDE_FLASH = "avrdude -p attiny2313a -c linuxspi -P /dev/spidev0.0:/dev/gpiochip0:25 -B 125000 -E noreset -x disable_no_cs -v -U flash:w:-:i"

CC := avr-gcc
OBJCOPY := avr-objcopy
OBJDUMP := avr-objdump
SIZE := avr-size

CPPFLAGS += -mmcu=$(MCU_PART) -DF_CPU=$(F_CPU) -I.
CFLAGS += -Os -g -Wall -Wextra $(EXTRA_CFLAGS)
ASFLAGS += $(CPPFLAGS) -x assembler-with-cpp
LDFLAGS += -mmcu=$(MCU_PART) -Wl,-Map=$(BUILD_DIR)/$(TARGET).map $(EXTRA_LDFLAGS)

ifeq ($(FREESTANDING),1)
CFLAGS += -ffreestanding
LDFLAGS += -nostdlib
endif

FUSES ?= $(AVR_ROOT)/fuses/$(MCU_PART).hex

ELF := $(BUILD_DIR)/$(TARGET).elf
HEX := $(BUILD_DIR)/$(TARGET).hex
MAP := $(BUILD_DIR)/$(TARGET).map
DUMP_HEX := $(BUILD_DIR)/dump.hex
MDB_FILE := $(BUILD_DIR)/mdb.txt

OBJS := $(addprefix $(BUILD_DIR)/,$(addsuffix .o,$(basename $(SRCS))))
DEPS := $(OBJS:.o=.d)

IPECMD := $(MPLABX_ROOT)/mplab_platform/mplab_ipe/ipecmd.sh \
	-TP$(PROGRAMMER) -P$(MCU_PART) -OR$(PROGRAM_IFACE)
MDBCMD := $(MPLABX_ROOT)/mplab_platform/bin/mdb.sh $(abspath $(MDB_FILE))

.PHONY: all clean size list flash flash_ipe flash_mdb dump fuses connect

all: $(HEX) size

$(BUILD_DIR):
	mkdir -p $@

$(BUILD_DIR)/%.o: %.c | $(BUILD_DIR)
	$(CC) $(CPPFLAGS) $(CFLAGS) -MMD -MP -c $< -o $@

$(BUILD_DIR)/%.o: %.S | $(BUILD_DIR)
	$(CC) $(ASFLAGS) $(CFLAGS) -MMD -MP -c $< -o $@

$(ELF): $(OBJS)
	$(CC) $(OBJS) $(LDFLAGS) -o $@

$(HEX): $(ELF)
	$(OBJCOPY) -O ihex $< $@

size: $(ELF)
	$(SIZE) --format=berkeley $<

list: $(ELF)
	$(OBJDUMP) -d -S $< > $(basename $<).S
#	$(OBJDUMP) -d -S $< > build/$@.S

connect:
	$(IPECMD) -OK

connect_remote:
	ssh $(RPI_HOST) $(RPI_AVRDUDE_CONNECT)

fuses:
	@test -f "$(FUSES)" || { echo "missing fuse image: $(FUSES)"; exit 1; }
	$(IPECMD) -MC -F$(abspath $(FUSES))

flash_ipe: $(HEX)
	$(IPECMD) -E -MP -F$(abspath $(HEX))

flash_remote: $(HEX)
	ssh $(RPI_HOST) $(RPI_AVRDUDE_FLASH) < $<

$(MDB_FILE): $(ELF)
	printf '%s\n' \
		"Device $(MDB_DEVICE)" \
		"set communication.interface $(MDB_INTERFACE)" \
		"Hwtool $(MDB_HWTOOL)" \
		"Program $(abspath $(ELF)) -debug" \
		"Reset" \
		"Run" > $@

flash_mdb: $(MDB_FILE)
	$(MDBCMD)

flash: flash_remote

reset_remote:
	ssh $(RPI_HOST) "avr-reset"

reset:	reset_remote

dump:
	$(IPECMD) -GF$(abspath $(DUMP_HEX))

clean:
	rm -rf $(BUILD_DIR)

-include $(DEPS)
