# Firmware

Host-side C++17 libraries and unit tests (protocol stacks, CRC reference models, shared data structures).

## Tests

From `Firmware/`:

```sh
make list
make test MODULE=hdlc
make test MODULE=crc
make test
make build
make clean
make distclean
```

Each testable module lives in its own directory, keeps tests under `test/`, and registers them in `module.mk`. Binaries go to `build/<module>/<module>_test`. Tests use [Google Test](https://github.com/google/googletest) (`gtest_main`).

The first `make test` clones googletest **v1.15.2** into `build/third_party/googletest` (requires `git`, network once). Override with `GTEST_TAG=...`. `make clean` removes test binaries and keeps the googletest fetch; `make distclean` removes all of `build/`.

Run a subset of tests:

```sh
make test MODULE=hdlc SIM_ARGS='--gtest_filter=HdlcByteStuff.*'
```

## Layout

| Path | Contents |
|------|----------|
| `hdlc/` | HDLC framing and protocol routing |
| `crc/` | CRC reference (`crcSaeJ1850`, matches FPGA `tb_crc` vectors) |
| `bootloader/` | MCU bootloader, protocol, and host client |
| `data_structures/` | Ring buffer, object pool, array list |
| `util/` | Span, bit helpers, static string |
| `hal/` | Clock, timer, and hardware interface headers |
| `can/` | CAN frame types |
| `logging/` | Logging utilities |
| `osal/` | Critical-section abstraction |
| `interfaces/` | Stream and memory interfaces |
| `bsp/` | Board support interface |
| `bare_metal/` | Task and scheduler headers |
| `math/` | Integer helpers |
| `Architecture/` | Network architecture notes |
| `mk/` | Shared Makefile rules (`host.mk`, `gtest.mk`, `modules.mk`) |
| `working.md` | Follow-up test infrastructure TODOs |
| `build/` | Test binaries (gitignored at repo root) |

Modules with `module.mk` are included in `make test`. Header-only or unfinished modules can omit that file until they have host tests.

## Adding a module

1. Create `Firmware/foo/` with library sources and `Firmware/foo/test/foo_test.cpp`.
2. Add `Firmware/foo/module.mk`:

```makefile
foo_SRCS := foo/test/foo_test.cpp foo/foo.cpp
foo_TEST := foo_test
```

Host tests that need logging or clocks can append `$(HOST_TEST_SUPPORT_SRCS)`.

3. `make test MODULE=foo`

Includes use the Firmware root: `#include "foo/foo.h"`, `#include "util/span.h"`.
