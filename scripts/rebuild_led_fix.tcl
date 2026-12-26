# =============================================================================
# Script : rebuild_led_fix.tcl
# Mo ta  : Cap nhat IP game_ip_1_0 (core_revision 4), tai su dung IP Cache de
#          build nhanh Bitstream + XSA moi (khong xung dot Vivado GUI dang mo),
#          nhung simon_game.elf va cap nhat tat ca file .bit/.xsa cho Vitis.
# =============================================================================

set proj_root "D:/Vivadoproject/game_ip"
set repo_dir  "$proj_root/ip_repo"
set ip_dir    "$repo_dir/game_ip_1_0"
set src_dir   "$proj_root/rtl_ip_src"
set bld_dir   "$proj_root/build_led_fix"
set elf_file  "$proj_root/simon_game/Debug/simon_game.elf"

# Luu lai Makefile BSP da sua loi Windows wildcard
set saved_mk [read [open "$ip_dir/drivers/game_ip_v1_0/src/Makefile" r]]

# 1. Cap nhat file VHDL trong ip_repo va tang core_revision -> 3
file copy -force "$src_dir/game_core.vhd"            "$ip_dir/hdl/game_core.vhd"
file copy -force "$src_dir/game_ip_v1_0_S00_AXI.vhd" "$ip_dir/hdl/game_ip_v1_0_S00_AXI.vhd"
file copy -force "$src_dir/game_ip_v1_0.vhd"         "$ip_dir/hdl/game_ip_v1_0.vhd"

file delete -force "$repo_dir/edit_game_ip_v1_0.xpr"
file delete -force "$repo_dir/edit_game_ip_v1_0.cache"
file delete -force "$repo_dir/edit_game_ip_v1_0.hw"
file delete -force "$repo_dir/edit_game_ip_v1_0.ip_user_files"
file delete -force "$repo_dir/edit_game_ip_v1_0.sim"

create_project -in_memory -part xc7a35ticsg324-1L
ipx::edit_ip_in_project -upgrade true -name edit_game_ip_v1_0 -directory $repo_dir "$ip_dir/component.xml"
update_compile_order -fileset sources_1

set core [ipx::current_core]
ipx::merge_project_changes files $core
ipx::merge_project_changes hdl_parameters $core
ipx::merge_project_changes ports $core
set_property core_revision 4 $core
ipx::create_xgui_files $core
ipx::update_checksums $core
ipx::check_integrity -quiet $core
ipx::save_core $core
close_project

# Khoi phuc Makefile BSP chuan Windows
set fp [open "$ip_dir/drivers/game_ip_v1_0/src/Makefile" w]
puts -nonewline $fp $saved_mk
close $fp

# 2. Tao project build sach (tranh lock file voi Vivado GUI dang mo game_ip.xpr)
file delete -force $bld_dir
create_project build_led_fix $bld_dir -part xc7a35ticsg324-1L
set_property board_part digilentinc.com:arty-a7-35:part0:1.0 [current_project]
set_property ip_repo_paths $repo_dir [current_project]
update_ip_catalog -rebuild

# Tai su dung OOC IP Cache cua game_ip.cache/ip de tiet kiem thoi gian tong hop
if {[file isdirectory "$proj_root/game_ip.cache/ip"]} {
    config_ip_cache -use_cache_location "$proj_root/game_ip.cache/ip"
}

add_files -fileset constrs_1 -norecurse "$proj_root/game_ip.srcs/constrs_1/new/arty_a7_35_game.xdc"

# 3. Tao Block Design design_1 y het cau truc he thong
create_bd_design "design_1"

create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz_1
set_property -dict [list \
    CONFIG.CLK_IN1_BOARD_INTERFACE {sys_clock} \
    CONFIG.RESET_BOARD_INTERFACE {reset} \
    CONFIG.RESET_TYPE {ACTIVE_LOW} \
    CONFIG.RESET_PORT {resetn} \
    CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {100.000} \
] [get_bd_cells clk_wiz_1]

apply_bd_automation -rule xilinx.com:bd_rule:board -config { Board_Interface {sys_clock ( System Clock ) } Manual_Source {Auto}} [get_bd_pins clk_wiz_1/clk_in1]
apply_bd_automation -rule xilinx.com:bd_rule:board -config { Board_Interface {reset ( System Reset ) } Manual_Source {New External Port (ACTIVE_LOW)}} [get_bd_pins clk_wiz_1/resetn]

create_bd_cell -type ip -vlnv xilinx.com:ip:microblaze:11.0 microblaze_0
apply_bd_automation -rule xilinx.com:bd_rule:microblaze -config { \
    axi_intc {0} \
    axi_periph {Enabled} \
    cache {None} \
    clk {/clk_wiz_1/clk_out1 (100 MHz)} \
    cores {1} \
    debug_module {Debug Only} \
    ecc {None} \
    local_mem {64KB} \
    preset {None} \
} [get_bd_cells microblaze_0]

set_property -dict [list CONFIG.RESET_BOARD_INTERFACE {reset} CONFIG.USE_BOARD_FLOW {true}] [get_bd_cells rst_clk_wiz_1_100M]
if {[llength [get_bd_nets -quiet -of_objects [get_bd_pins rst_clk_wiz_1_100M/ext_reset_in]]] == 0} {
    connect_bd_net [get_bd_ports reset] [get_bd_pins rst_clk_wiz_1_100M/ext_reset_in]
}

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_uartlite:2.0 axi_uartlite_0
set_property -dict [list CONFIG.UARTLITE_BOARD_INTERFACE {usb_uart} CONFIG.C_BAUDRATE {9600}] [get_bd_cells axi_uartlite_0]
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
    Clk_master {/clk_wiz_1/clk_out1 (100 MHz)} Clk_slave {Auto} Clk_xbar {Auto} \
    Master {/microblaze_0 (Periph)} Slave {/axi_uartlite_0/S_AXI} ddr_seg {Auto} \
    intc_ip {New AXI Interconnect} master_apm {0} \
} [get_bd_intf_pins axi_uartlite_0/S_AXI]
apply_bd_automation -rule xilinx.com:bd_rule:board -config { Board_Interface {usb_uart ( USB UART ) } Manual_Source {Auto}} [get_bd_intf_pins axi_uartlite_0/UART]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 axi_gpio_0
set_property -dict [list CONFIG.GPIO_BOARD_INTERFACE {dip_switches_4bits} CONFIG.USE_BOARD_FLOW {true}] [get_bd_cells axi_gpio_0]
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
    Clk_master {/clk_wiz_1/clk_out1 (100 MHz)} Clk_slave {Auto} Clk_xbar {Auto} \
    Master {/microblaze_0 (Periph)} Slave {/axi_gpio_0/S_AXI} ddr_seg {Auto} \
    intc_ip {/microblaze_0_axi_periph} master_apm {0} \
} [get_bd_intf_pins axi_gpio_0/S_AXI]
apply_bd_automation -rule xilinx.com:bd_rule:board -config { Board_Interface {dip_switches_4bits ( 4 Switches ) } Manual_Source {Auto}} [get_bd_intf_pins axi_gpio_0/GPIO]

create_bd_cell -type ip -vlnv xilinx.com:user:game_ip:1.0 game_ip_0
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
    Clk_master {/clk_wiz_1/clk_out1 (100 MHz)} Clk_slave {Auto} Clk_xbar {Auto} \
    Master {/microblaze_0 (Periph)} Slave {/game_ip_0/S00_AXI} ddr_seg {Auto} \
    intc_ip {/microblaze_0_axi_periph} master_apm {0} \
} [get_bd_intf_pins game_ip_0/S00_AXI]

create_bd_port -dir I -from 3  -to 0 btn_0
create_bd_port -dir O -from 3  -to 0 led_0
create_bd_port -dir O -from 11 -to 0 rgb_0

connect_bd_net [get_bd_ports btn_0] [get_bd_pins game_ip_0/btn_i]
connect_bd_net [get_bd_ports led_0] [get_bd_pins game_ip_0/led_o]
connect_bd_net [get_bd_ports rgb_0] [get_bd_pins game_ip_0/rgb_o]

assign_bd_address
validate_bd_design
save_bd_design

set bd_file [get_files design_1.bd]
generate_target all $bd_file
set wrapper_path [make_wrapper -files $bd_file -top]
add_files -norecurse $wrapper_path
set_property top design_1_wrapper [current_fileset]
update_compile_order -fileset sources_1

# 4. Chay Synthesis & Implementation & Write Bitstream
launch_runs synth_1 -jobs 4
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] != "100%"} { error "LOI: Synthesis that bai!" }

launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} { error "LOI: Write Bitstream that bai!" }

open_run impl_1
set raw_bit "$bld_dir/build_led_fix.runs/impl_1/design_1_wrapper.bit"
write_hw_platform -fixed -include_bit -force -file "$proj_root/design_1_wrapper.xsa"

# Cap nhat file .bit cho Vitis IDE (Program Device / Launch Hardware dung ngay)
foreach dst_bit [list \
    "$proj_root/design_1_wrapper/hw/design_1_wrapper.bit" \
    "$proj_root/design_1_wrapper/export/design_1_wrapper/hw/design_1_wrapper.bit" \
    "$proj_root/simon_game/_ide/bitstream/design_1_wrapper.bit" \
] {
    if {[file isdirectory [file dirname $dst_bit]]} {
        file copy -force $raw_bit $dst_bit
    }
}
foreach dst_xsa [list \
    "$proj_root/design_1_wrapper/hw/design_1_wrapper.xsa" \
    "$proj_root/design_1_wrapper/export/design_1_wrapper/hw/design_1_wrapper.xsa" \
] {
    if {[file isdirectory [file dirname $dst_xsa]]} {
        file copy -force "$proj_root/design_1_wrapper.xsa" $dst_xsa
    }
}

# Nhung luon simon_game.elf vao simon_game_ready_to_flash.bit
if {[file exists $elf_file]} {
    add_files -fileset sources_1 -norecurse $elf_file
    set_property SCOPED_TO_REF design_1 [get_files -all -of_objects [get_fileset sources_1] $elf_file]
    set_property SCOPED_TO_CELLS { microblaze_0 } [get_files -all -of_objects [get_fileset sources_1] $elf_file]
    write_bitstream -force "$proj_root/simon_game_ready_to_flash.bit"
}

puts "=== HOAN TAT CAP NHAT BITSTREAM & XSA TACH BIET RGB / LED DON ==="
close_project
exit
