# Regenerate FPGA/vivado/cpu from tracked sources under FPGA/cpu/.
# Usage:
#   vivado -mode gui   -source FPGA/cpu/scripts/create_project.tcl
#   vivado -mode batch -source FPGA/cpu/scripts/create_project.tcl
#
# Vivado 2026.1 picks the first license tier in the .lic file. If Alveo is
# listed first, Artix-7 parts are hidden. For this Nexys Video build:
#   XILINXD_LICENSE_FILE=$HOME/.Xilinx_BASIC/Xilinx.lic vivado ...

set script_dir [file dirname [file normalize [info script]]]
set cpu_root   [file normalize [file join $script_dir ..]]
set fpga_root  [file normalize [file join $cpu_root ..]]
set vivado_dir [file join $fpga_root vivado cpu]
set rtl_dir    [file join $cpu_root rtl]
set rtl_shared [file join $fpga_root rtl]

set proj_name cpu
set part      xc7a200tsbg484-1
set board     digilentinc.com:nexys_video:part0:1.2

file mkdir $vivado_dir
create_project -force $proj_name $vivado_dir -part $part

set board_repo_candidates [list]
if {[info exists env(APPDATA)]} {
    lappend board_repo_candidates \
        [file normalize [file join $env(APPDATA) Xilinx Vivado 2026.1 xhub board_store xilinx_board_store]] \
        [file normalize [file join $env(APPDATA) Xilinx Vivado 2025.2 xhub board_store xilinx_board_store]]
}
if {[info exists env(HOME)]} {
    lappend board_repo_candidates \
        [file normalize [file join $env(HOME) .Xilinx Vivado 2026.1 xhub board_store xilinx_board_store]] \
        [file normalize [file join $env(HOME) .Xilinx Vivado 2025.2 xhub board_store xilinx_board_store]]
}

set board_repo ""
foreach cand $board_repo_candidates {
    if {[file isdirectory $cand]} {
        set board_repo $cand
        break
    }
}
if {$board_repo ne ""} {
    set_property board_part_repo_paths $board_repo [current_project]
    set_property board_part $board [current_project]
} else {
    puts "WARNING: board repo not found — continuing without board_part (part $part)"
}

create_ip -name clk_wiz -vendor xilinx.com -library ip -module_name clk_wiz_0
set_property -dict [list \
    CONFIG.PRIM_IN_FREQ {100.000} \
    CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {140.000} \
] [get_ips clk_wiz_0]
generate_target all [get_ips clk_wiz_0]

# Compile order: package -> interface -> modules (Vivado resolves deps via update_compile_order)
set rtl_files [list \
    [file join $rtl_dir cpu_config_pkg.sv] \
    [file join $rtl_dir bus_interface.sv] \
    [file join $rtl_dir bus_adapter.sv] \
    [file join $rtl_dir rv32defs.sv] \
    [file join $rtl_dir rv32decoder.sv] \
    [file join $rtl_dir rv32cpu.sv] \
    [file join $rtl_dir rv32csr.sv] \
    [file join $rtl_dir rv32csr_same_cycle.sv] \
    [file join $rtl_dir reset_control.sv] \
    [file join $rtl_dir block_rom.sv] \
    [file join $rtl_dir block_sram.sv] \
    [file join $rtl_dir gpio.sv] \
    [file join $rtl_dir uart_periph.sv] \
    [file join $rtl_dir spi_periph.sv] \
    [file join $rtl_dir rv32_machine_timers.sv] \
    [file join $rtl_dir watchdog.sv] \
    [file join $rtl_dir debug_uart_controller.sv] \
    [file join $rtl_dir system_peripherals.sv] \
    [file join $rtl_dir system.sv] \
    [file join $rtl_shared queue.sv] \
    [file join $rtl_shared uart.sv] \
    [file join $rtl_shared spi_master.sv] \
]
add_files -norecurse $rtl_files

# Packages/interfaces require SystemVerilog; default Verilog mode rejects them.
foreach f [get_files -of_objects [get_filesets sources_1] *.sv] {
    set_property file_type SystemVerilog $f
}

# Compile order: package -> interface -> modules (must precede block_rom)
set pkg_sv [get_files -quiet [file join $rtl_dir cpu_config_pkg.sv]]
set if_sv  [get_files -quiet [file join $rtl_dir bus_interface.sv]]
if {$pkg_sv ne "" && $if_sv ne ""} {
    reorder_files -fileset sources_1 -front [list $pkg_sv $if_sv]
}

update_compile_order -fileset sources_1

set mem_dir [file join $cpu_root mem]
set firmware_hex [file join $mem_dir bootloader.hex]
set mem_files [list]
foreach pattern {*.hex *.regs *.sram} {
    foreach mem_file [glob -nocomplain -directory $mem_dir $pattern] {
        lappend mem_files $mem_file
    }
}

if {[llength $mem_files] > 0} {
    add_files -norecurse $mem_files
    foreach mem_file $mem_files {
        set mem_obj [get_files -quiet $mem_file]
        set_property file_type {Memory Initialization Files} $mem_obj
        set_property USED_IN_SIMULATION 1 $mem_obj
        set_property USED_IN_SYNTHESIS 0 $mem_obj
    }
    if {[file exists $firmware_hex]} {
        set_property USED_IN_SYNTHESIS 1 [get_files -quiet $firmware_hex]
    }
} else {
    puts "WARNING: no memory init files found under $mem_dir — run make -C [file join $cpu_root firmware] and make -C [file join $cpu_root test-fw] build"
}

set sim_copy_tcl [file normalize [file join $script_dir copy_firmware_sim.tcl]]
if {[file exists $sim_copy_tcl]} {
    set_property xsim.simulate.custom_tcl $sim_copy_tcl [get_filesets sim_1]
}

add_files -fileset constrs_1 -norecurse [file join $cpu_root constr nexys_video.xdc]

add_files -fileset sim_1 -norecurse [list \
    [file join $cpu_root sim test_data_pkg.sv] \
    [file join $cpu_root sim system_tb.sv] \
]
foreach f [get_files -of_objects [get_filesets sim_1] *.sv] {
    set_property file_type SystemVerilog $f
}
set_property top system [current_fileset]
set_property top system_tb [get_filesets sim_1]
set_property top_lib xil_defaultlib [get_filesets sim_1]

source [file join $script_dir set_rtl_build_id.tcl]
set_rtl_build_id

set copy_tcl [file normalize [file join $script_dir copy_firmware.tcl]]
add_files -fileset utils_1 -norecurse $copy_tcl
set_property STEPS.SYNTH_DESIGN.TCL.PRE $copy_tcl [get_runs synth_1]

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts "Project created at $vivado_dir/$proj_name.xpr"
