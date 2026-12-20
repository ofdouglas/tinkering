# AVR

Bare-metal AVR firmware experiments. Each project lives in its own directory and includes the shared rules in `mk/avr.mk`.

## Layout

| Path | Contents |
|------|----------|
| `attiny2313a-hello/` | Freestanding assembly: 1 ms tick, PD6 LED, UART hello |
| `attiny2313a-blink/` | AVR-GCC C blink on PD6 |
| `fuses/` | Fuse images used by `make fuses` |
| `mk/avr.mk` | Shared compile, flash, dump, and debug rules |

Build artifacts go in each project's `build/` directory.

## Build

From `avr/`:

```sh
make
make -C attiny2313a-hello
make -C attiny2313a-blink
```

Useful project targets: `all`, `size`, `list`, `clean`, `connect`, `flash`, `flash_ipe`, `flash_mdb`, `dump`, `fuses`.

Programming uses MPLAB IPE with a PICkit 5 (`PROGRAMMER=PPK5`, `PROGRAM_IFACE=ISP`). Override `MPLABX_ROOT` if MPLAB X is installed elsewhere.

## Add a project

1. Create `avr/<name>/` with sources and a `Makefile`.
2. Set `AVR_ROOT`, `TARGET`, `MCU_PART`, `F_CPU`, and `SRCS`.
3. Set `FREESTANDING := 1` for `-nostdlib` images that supply their own reset path.
4. Add a fuse image at `fuses/$(MCU_PART).hex` when `make fuses` is needed.

```makefile
AVR_ROOT := ..

TARGET := my-project
MCU_PART := attiny2313a
F_CPU := 16000000UL
SRCS := main.c

include $(AVR_ROOT)/mk/avr.mk
```
