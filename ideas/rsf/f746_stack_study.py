#!/usr/bin/env python3
"""Replay STM32F746 GCC firmware and compare stack-call costs.

Requires arm-none-eabi GCC/binutils, GNU make, gdb-multiarch and unicorn==2.1.4.
Usage: python3 f746_stack_study.py FIRMWARE_DIR --output f746_stack_results.json
The builds and alternate linker script are created in a temporary directory.
"""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import struct
import subprocess
import tempfile

import unicorn as uc
from unicorn import arm_const as arm


FLASH = 0x08000000
RAM = 0x20000000
ETH = 0x40028000
MII = ETH + 0x10
MII_DATA = ETH + 0x14
DMA_BUS_MODE = ETH + 0x1000
DMA_STATUS = ETH + 0x1014
IRQ_RETURN = FLASH + 0xF0000
UART_DMA_CR = 0x400264B8
UART_DMA_STATUS = 0x40026404
CALLEE = {"r4", "r5", "r6", "r7", "r8", "r9", "sl", "fp", "r10", "r11"}
MII_VALUES = {1: 0x24, 2: 0x0007, 3: 0xC130, 5: 0x100}


def command(*args):
    return subprocess.check_output(args, text=True)


def build(source, root, dtcm):
    build_dir = root / ("dtcm" if dtcm else "ram")
    build_dir.mkdir()
    make_args = ["make", "-s", "-j4", f"BUILD_DIR={build_dir}"]
    if dtcm:
        original = (source / "STM32F746NGHX_FLASH.ld").read_text()
        edits = {
            "  RAM   (xrw)": "  DTCM (xrw) : ORIGIN = 0x20000000, LENGTH = 64K\n  RAM   (xrw)",
            "_estack = ORIGIN(RAM) + LENGTH(RAM);": "_estack = ORIGIN(DTCM) + LENGTH(DTCM);",
            "    . += Stack_Size;": "",
            "  /DISCARD/": "  .dtcm_stack (_estack - Stack_Size) (NOLOAD) : { . += Stack_Size; } > DTCM\n\n  /DISCARD/",
        }
        for old, new in edits.items():
            if original.count(old) != 1:
                raise ValueError(f"Unexpected linker script near {old!r}")
            original = original.replace(old, new)
        script = build_dir / "stack.ld"
        script.write_text(original)
        make_args.append(f"LINKER_SCRIPT={script}")
    with (build_dir / "build.log").open("w") as log:
        subprocess.run([*make_args, "all"], cwd=source, stdout=log, stderr=log, check=True)
    return build_dir / "f746g-disco.elf"


class Image:
    def __init__(self, elf):
        self.binary = elf.with_suffix(".bin").read_bytes()
        names = command("arm-none-eabi-nm", "-n", "-C", str(elf))
        self.symbols = {name: int(address, 16) for address, _, name in
                        re.findall(r"^(\w+) (\w) (.+)$", names, re.M)}
        dis = command("arm-none-eabi-objdump", "-d", "-C", "--no-show-raw-insn", str(elf))
        self.ops = {}
        self.owner = {}
        current = None
        for line in dis.splitlines():
            header = re.match(r"^[\da-f]+ <(.+)>:", line)
            if header:
                current = header[1]
            instruction = re.match(r"^\s*([\da-f]+):\s+(\S+)\s*(.*)", line)
            if instruction:
                pc = int(instruction[1], 16)
                self.ops[pc] = (instruction[2], instruction[3].split("@")[0].strip())
                self.owner[pc] = current
        kick, = (pc for pc, (op, arg) in self.ops.items()
                 if self.owner[pc] == "main" and op == "bl" and "<Watchdog::kick()>" in arg)
        targets = {int(arg.split()[0], 16) for pc, (op, arg) in self.ops.items()
                   if self.owner[pc] == "main" and pc > kick and op.startswith("b")
                   and re.match(r"^[0-9a-f]+ <", arg)}
        self.loop, = (target for target in targets if kick - 8 <= target <= kick)
        exprs = ["(long)&((Bsp*)0)->uart_", "(long)&((Ethernet*)0)->state_",
                 "(long)&((Ethernet*)0)->free_index_", "(long)&((Ethernet*)0)->pending_index_"]
        args = ["gdb-multiarch", "-nx", "-q", "-batch", str(elf)]
        for expr in exprs:
            args += ["-ex", "p/d " + expr]
        self.uart_offset, self.state_offset, self.free_offset, self.pending_offset = map(
            int, re.findall(r"^\$\d+ = (\d+)$", command(*args), re.M))


def reg_transfer(op, args):
    """Registers moved by a stack-pointer writeback instruction, in address order."""
    mnemonic = op.split(".")[0]
    if mnemonic in ("push", "pop") or (mnemonic in ("stmdb", "ldmia") and args.startswith("sp!")):
        regs = re.search(r"\{([^}]+)\}", args)
        return regs[1].split(", ") if regs else []
    if mnemonic in ("str", "ldr") and ("[sp, #-" in args and "]!" in args or "[sp], #" in args):
        return [args.split(",")[0]]
    return []


class Trace:
    def __init__(self, image, starting_sp):
        self.image = image
        self.sp = starting_sp
        self.min_sp = starting_sp
        self.pcs = []
        self.stack_bytes = Counter()
        self.words = Counter()
        self.groups = Counter()
        self.functions = Counter()
        self.calls = Counter()
        self.last_transfer_instruction = -1
        self.register_index = 0
        self.saved_link_words = 0
        self.save_group_sizes = Counter()
        self.live_slots = set()
        self.peak_save_words = 0
        self.mmio = Counter()

    def code(self, pc, sp):
        self.pcs.append(pc)
        self.min_sp = min(self.min_sp, sp)
        op, args = self.image.ops[pc]
        if op in ("bl", "blx"):
            self.calls[args] += 1

    def memory(self, pc, address, size, write):
        direction = "write" if write else "read"
        self.stack_bytes[direction] += size
        op, args = self.image.ops[pc]
        regs = reg_transfer(op, args)
        if not regs:
            return
        # Unicorn emits an individual word event for each Thumb register-list transfer.
        if self.last_transfer_instruction != len(self.pcs):
            self.register_index = 0
            self.last_transfer_instruction = len(self.pcs)
        word_index = self.register_index
        assert size == 4 and word_index < len(regs), (hex(pc), regs, size, word_index)
        reg = regs[word_index]
        self.register_index += 1
        if write and reg == "lr":
            self.saved_link_words += 1
        if reg not in CALLEE and reg not in ("pc", "lr"):
            return
        if not any(r in CALLEE or r in ("pc", "lr") for r in regs[:word_index]):
            self.groups[direction] += 1
            if write:
                preserved = sum(r in CALLEE or r in ("pc", "lr") for r in regs)
                self.save_group_sizes[preserved] += 1
        self.words[direction] += 1
        self.functions[self.image.owner[pc], direction] += 1
        if write:
            self.live_slots.add(address)
            self.peak_save_words = max(self.peak_save_words, len(self.live_slots))
        else:
            self.live_slots.discard(address)

    def result(self):
        w, r = self.words["write"], self.words["read"]
        assert w == r and not self.live_slots, (w, r, self.live_slots)
        names = sorted({name for name, direction in self.functions})
        return {
            "instructions": len(self.pcs),
            "instruction_path_sha256": hashlib.sha256(b"".join(struct.pack("<I", pc) for pc in self.pcs)).hexdigest(),
            "calls_bl_blx": self.calls.total(),
            "save_words": w, "restore_words": r, "saved_lr_words": self.saved_link_words,
            "save_instructions": self.groups["write"], "restore_instructions": self.groups["read"],
            "peak_live_saved_words_above_entry": self.peak_save_words,
            "deepest_sp_bytes_below_entry": self.sp - self.min_sp,
            "all_stack_bytes_written": self.stack_bytes["write"], "all_stack_bytes_read": self.stack_bytes["read"],
            "other_stack_bytes_written": self.stack_bytes["write"] - 4*w,
            "other_stack_bytes_read": self.stack_bytes["read"] - 4*r,
            "saved_words_by_function": {name: self.functions[name, "write"] for name in names},
            "save_group_size_histogram": dict(sorted(self.save_group_sizes.items())),
            "mii_register_reads": self.mmio["mii_reads"],
        }


class Board:
    """Controlled scheduler time and PHY; actual firmware executes the measured paths."""
    def __init__(self, image):
        self.img = image
        self.syms = image.symbols
        self.mu = uc.Uc(uc.UC_ARCH_ARM, uc.UC_MODE_THUMB | uc.UC_MODE_MCLASS)
        self.mu.ctl_set_cpu_model(arm.UC_CPU_ARM_CORTEX_M7)
        self.mu.mem_map(FLASH, 0x100000)
        self.mu.mem_map(RAM, 0x50000)
        self.mu.mem_map(0x40000000, 0x30000)
        self.mu.mem_map(0xE000E000, 0x2000)
        self.mu.mem_write(FLASH, image.binary)
        self.top = self.syms["_estack"]
        self.eth = self.syms["(anonymous namespace)::ethernet"]
        self.tick = self.syms["(anonymous namespace)::sys_tick_count"]
        self.delay = 0
        self.busy = 0
        self.phy_reg = 0
        self.trace = None
        self.return_to_loop = False
        self.entered_loop = False
        self.mu.hook_add(uc.UC_HOOK_CODE, self.on_code)
        self.mu.hook_add(uc.UC_HOOK_MEM_READ | uc.UC_HOOK_MEM_WRITE, self.on_mmio,
                         begin=ETH, end=ETH + 0x1fff)
        self.mu.hook_add(uc.UC_HOOK_MEM_READ | uc.UC_HOOK_MEM_WRITE, self.on_stack,
                         begin=self.top-8192, end=self.top-1)
        self.run(self.syms["Reset_Handler"], image.loop, 500000)
        assert self.read32(self.syms["Ethernet::instance_"]) == self.eth

    def read32(self, addr):
        return struct.unpack("<I", self.mu.mem_read(addr, 4))[0]

    def write32(self, addr, value):
        self.mu.mem_write(addr, struct.pack("<I", value))

    def run(self, start, stop, limit=200000):
        self.mu.emu_start(start | 1, stop, count=limit)
        pc = self.mu.reg_read(arm.UC_ARM_REG_PC)
        assert pc == stop or (self.return_to_loop and pc == self.img.loop), (hex(start), hex(pc), hex(stop))

    def on_code(self, mu, pc, size, _):
        if pc == self.syms["Bsp::init()"]:
            # Omit oscillators, timers, GPIO and reset diagnostics during boot.
            # Preserve real UART setup, object layout, and the subsequent logging path.
            assert self.trace is None
            uart = self.syms["(anonymous namespace)::bsp"] + self.img.uart_offset
            self.write32(self.syms["logging::log_sink_"], uart)
            mu.reg_write(arm.UC_ARM_REG_R0, uart)
            mu.reg_write(arm.UC_ARM_REG_PC, self.syms["Uart::init()"] | 1)
            return
        if pc == self.img.loop and self.return_to_loop:
            if self.entered_loop:
                mu.emu_stop()
                return
            self.entered_loop = True
        if self.trace is not None:
            self.trace.code(pc, mu.reg_read(arm.UC_ARM_REG_SP))

    def on_mmio(self, mu, access, addr, size, value, _):
        if access == uc.UC_MEM_WRITE and addr == MII and value & 1:
            self.busy = self.delay
            self.phy_reg = (value >> 6) & 31
        if access != uc.UC_MEM_READ:
            return
        if addr == DMA_BUS_MODE:
            self.write32(addr, self.read32(addr) & ~1)
        elif addr == MII:
            if self.trace:
                self.trace.mmio["mii_reads"] += 1
            if self.busy:
                self.busy -= 1
            else:
                self.write32(addr, self.read32(addr) & ~1)
        elif addr == MII_DATA:
            self.write32(addr, MII_VALUES[self.phy_reg])

    def on_stack(self, mu, access, addr, size, value, _):
        if self.trace is not None:
            self.trace.memory(mu.reg_read(arm.UC_ARM_REG_PC), addr, size, access == uc.UC_MEM_WRITE)

    def pass_at(self, ms, busy_reads=0):
        self.write32(self.tick, ms)
        self.delay = busy_reads
        self.entered_loop = False
        self.return_to_loop = True
        self.trace = Trace(self.img, self.mu.reg_read(arm.UC_ARM_REG_SP))
        self.run(self.img.loop, IRQ_RETURN)
        self.return_to_loop = False
        trace, self.trace = self.trace, None
        assert self.mu.reg_read(arm.UC_ARM_REG_SP) == trace.sp
        return trace.result()

    def complete_tx(self):
        # Complete one DMA descriptor. Invoke the software handler only; hardware
        # exception entry, preemption, exception return and wire time are outside this window.
        ring = self.read32(ETH + 0x1000 + 0x10)
        index = self.read32(self.eth + self.img.pending_offset)
        desc = ring
        for _ in range(index):
            desc = self.read32(desc + 12)
        flags = self.read32(desc)
        assert flags >> 31 and self.read32(desc + 4) & 0x1fff == 64
        assert bytes(self.mu.mem_read(self.read32(desc + 8), 64)) == bytes(range(64))
        self.write32(desc, flags & ~(1 << 31))
        self.write32(DMA_STATUS, 1)
        result = self.software_handler("ETH_IRQHandler")
        assert self.read32(self.eth + self.img.pending_offset) == self.read32(self.eth + self.img.free_offset)
        return result

    def drain_uart(self):
        # One software handler per completed DMA buffer. The firmware may start
        # a second transfer if another message was queued while the first ran.
        results = []
        while self.read32(UART_DMA_CR) & 1:
            assert len(results) < 8
            self.write32(UART_DMA_CR, self.read32(UART_DMA_CR) & ~1)
            self.write32(UART_DMA_CR + 4, 0)
            self.write32(UART_DMA_STATUS, 1 << 27)
            results.append(self.software_handler("DMA2_Stream7_IRQHandler"))
        return results

    def software_handler(self, name):
        ctx = self.mu.context_save()
        self.trace = Trace(self.img, self.mu.reg_read(arm.UC_ARM_REG_SP))
        self.mu.reg_write(arm.UC_ARM_REG_LR, IRQ_RETURN | 1)
        self.run(self.syms[name], IRQ_RETURN)
        trace, self.trace = self.trace, None
        assert self.mu.reg_read(arm.UC_ARM_REG_SP) == trace.sp
        self.mu.context_restore(ctx)
        return trace.result()



def exercise(image):
    board = Board(image)
    board.drain_uart()
    board.pass_at(50)
    board.drain_uart()
    board.pass_at(100)
    board.drain_uart()
    assert bytes(board.mu.mem_read(board.eth + image.state_offset, 1)) == b"\x02"
    results = {"idle": board.pass_at(101), "link_ready": board.pass_at(150),
               "link_busy_8_reads": board.pass_at(200, busy_reads=8),
               "tx_led_link": board.pass_at(500)}
    results["tx_completion_software"] = board.complete_tx()
    # Arrange that only the uptime logger is due at 2000 ms.
    board.pass_at(1999)
    board.complete_tx()
    results["uptime_log"] = board.pass_at(2000)
    message_size = board.read32(UART_DMA_CR + 4)
    message_address = board.read32(UART_DMA_CR + 12)
    assert b"Uptime: 2000 ms / 0 ms" in bytes(board.mu.mem_read(message_address, message_size))
    results["uart_completion_software"], = board.drain_uart()
    assert results["idle"]["save_words"] == 0 and results["idle"]["calls_bl_blx"] == 5
    assert results["link_ready"]["save_words"] == 16
    assert results["link_busy_8_reads"]["mii_register_reads"] == results["link_ready"]["mii_register_reads"] + 8
    assert results["tx_completion_software"]["save_words"] >= 8
    assert any(name.startswith("Uart::write") for name in results["uptime_log"]["saved_words_by_function"])
    return results


def scheduled_epoch(image):
    """2 seconds after link-up, one poll pass per software millisecond."""
    board = Board(image)
    for t in (0, 50, 100):
        board.pass_at(t)
        board.drain_uart()
    assert bytes(board.mu.mem_read(board.eth + image.state_offset, 1)) == bytes([2])
    entry_sp_from_top = board.top - board.mu.reg_read(arm.UC_ARM_REG_SP)
    freq, totals, saved_by_function = Counter(), Counter(), Counter()
    group_sizes = Counter()
    by_event = {}
    peak = deepest = 0

    def record(label, result):
        nonlocal peak, deepest
        freq[label] += 1
        peak = max(peak, result["peak_live_saved_words_above_entry"])
        deepest = max(deepest, result["deepest_sp_bytes_below_entry"])
        saved_by_function.update(result["saved_words_by_function"])
        group_sizes.update(result["save_group_size_histogram"])
        event_totals = by_event.setdefault(label, Counter())
        for key in ("instructions", "calls_bl_blx", "save_words", "restore_words",
                    "save_instructions", "restore_instructions", "saved_lr_words",
                    "all_stack_bytes_written", "all_stack_bytes_read"):
            totals[key] += result[key]
            event_totals[key] += result[key]

    for ms in range(101, 2101):
        result = board.pass_at(ms)
        if ms % 2000 == 0:
            label = "uptime_tx_led_link"
        elif ms % 500 == 0:
            label = "tx_led_link"
        elif ms % 50 == 0:
            label = "link"
        else:
            label = "idle"
            assert result["save_words"] == 0 and result["calls_bl_blx"] == 5
        record(label, result)
        if board.read32(board.eth + image.free_offset) != board.read32(board.eth + image.pending_offset):
            record("eth_completion_software", board.complete_tx())
        for irq in board.drain_uart():
            record("uart_completion_software", irq)
    assert freq["idle"] == 1960 and freq["eth_completion_software"] == 4
    assert sum(n * count for n, count in group_sizes.items()) == totals["save_words"]
    assert sum(group_sizes.values()) == totals["save_instructions"]
    return {"frequency": dict(freq), "save_group_size_histogram": dict(sorted(group_sizes.items())), "total": dict(totals), "by_event": by_event,
            "saved_words_by_function": dict(saved_by_function),
            "peak_live_saved_words_above_loop_entry": peak,
            "stack_bytes_from_top_at_loop_entry": entry_sp_from_top,
            "deepest_sp_bytes_below_loop_entry": deepest}


def cost_model(event):
    # Serialized, single-issue reference model. Each other instruction costs one
    # ideal cycle. Both sides have the same return redirection cost (zero here).
    # Measured group counts are Thumb push/pop encodings, not cycle measurements.
    words = event["save_words"] + event["restore_words"]
    groups = event["save_instructions"] + event["restore_instructions"]
    other = event["instructions"] - groups
    return {
        "other_instruction_slots": other,
        "scalar_stack_issue_slots": words,
        "register_list_issue_slots": groups,
        "one_cycle_per_word_zero_setup": other + words,
        "two_cycles_per_word_zero_setup": other + 2*words,
        "one_cycle_per_word_one_setup_per_list": other + words + groups,
        "scalar_rs_with_one_rsp_bubble_between_words_of_each_list": other + words + (words - groups),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("firmware", type=Path)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    source = args.firmware.resolve()
    with tempfile.TemporaryDirectory(prefix="f746-stack-study-") as temp:
        images = [Image(build(source, Path(temp), dtcm)) for dtcm in (False, True)]
        assert [x.symbols["_estack"] for x in images] == [0x20050000, 0x20010000]
        assert images[0].symbols["_sdata"] == images[1].symbols["_sdata"]
        events = exercise(images[0])
        dtcm_events = exercise(images[1])
        for name, baseline in events.items():
            for key, value in baseline.items():
                if key not in ("instructions", "instruction_path_sha256"):
                    assert value == dtcm_events[name][key], (name, key)
        for name in ("idle", "link_ready", "link_busy_8_reads"):
            assert events[name]["instruction_path_sha256"] == dtcm_events[name]["instruction_path_sha256"]
        epochs = [scheduled_epoch(image) for image in images]
        assert epochs[0]["frequency"] == epochs[1]["frequency"]
        assert epochs[0]["saved_words_by_function"] == epochs[1]["saved_words_by_function"]
        models = {}
        for extra_idle in (0, 18000):
            total = epochs[0]["total"].copy()
            for key in total:
                total[key] += extra_idle * events["idle"][key]
            models[str(2000 + extra_idle)] = cost_model(total)
        busy_total = {k: value - epochs[0]["by_event"]["idle"][k]
                      for k, value in epochs[0]["total"].items()}
        active_model = cost_model(busy_total)
        auto_ra = {}
        for name in ("idle", "link_ready", "link_busy_8_reads"):
            e = events[name]
            # All LR saves on these three paths pair with a PC restore.
            auto_ra[name] = {"stacked_return_pairs_in_link_register_abi": e["saved_lr_words"],
                             "stacked_return_pairs_if_all_calls_stack": e["calls_bl_blx"],
                             "extra_32bit_transfers": 2*(e["calls_bl_blx"]-e["saved_lr_words"])}
        output = {
            "compiler": command("arm-none-eabi-g++", "--version").splitlines()[0],
            "unicorn": uc.__version__,
            "firmware_main_sha256": hashlib.sha256((source/"main.cpp").read_bytes()).hexdigest(),
            "ram_dtcm_image_sha256": [hashlib.sha256(x.binary).hexdigest() for x in images],
            "ram_dtcm_stack_top": [hex(x.symbols["_estack"]) for x in images],
            "modeled_clock": "SysTick supplied by harness; no asynchronous SysTick or LPTIM interrupt. EarlyClock timer held at zero.",
            "ram_dtcm_save_and_restore_counts_match": True,
            "hardware_cycles_measured": False,
            "scope": "The two-second window starts after link-up, software handles each completion immediately, and startup and hardware exception stacking are excluded.",
            "dtcm_instruction_counts": {k:v["instructions"] for k,v in dtcm_events.items()},
            "identical_instruction_paths": {k: v["instruction_path_sha256"] == dtcm_events[k]["instruction_path_sha256"] for k,v in events.items()},
            "automatic_return_address_stacking": auto_ra,
            "two_second_epoch": epochs[0],
            "dtcm_epoch_instructions": epochs[1]["total"]["instructions"],
            "epoch_model_by_assumed_poll_passes": models,
            "two_second_epoch_active_event_model": active_model,
            "model_assumptions": [
                "One ideal cycle for every executed instruction outside register-save/restore groups, including calls and returns.",
                "Groups transfer 32-bit words serially. Vary word cost (1 or 2 cycles) and per-list setup (0 or 1).",
                "Ordinary frame memory, fetch stalls, return redirection, preemption, and Fmax changes receive no differential speedup.",
                "Scalar issue counts assume one instruction per preserved word; a register-list encoding issues one instruction per group.",
                "The RSP sensitivity adds one cycle between consecutive scalar pushes or pops from the same original list; scheduling across lists is unchanged.",
                "Two-second timestamps and immediately serviced DMA completions are supplied inputs. 20000-pass case extrapolates 18000 additional identical idle passes.",
            ],
            "events": events,
            "idealized_single_issue_model": {k:cost_model(v) for k,v in events.items()},
        }
        args.output.write_text(json.dumps(output, indent=2) + "\n")


if __name__ == "__main__":
    main()
