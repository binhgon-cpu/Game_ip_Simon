# =============================================================================
# Script : build_soc_and_bitstream.tcl
# Mo ta  : Xay dung Block Design SoC MicroBlaze + game_ip_0 tren Arty A7-35T,
#          tong hop, sinh Bitstream (.bit) va xuat phan cung (.xsa).
# =============================================================================

set proj_dir "D:/Vivadoproject/game_ip"
open_project "$proj_dir/game_ip.xpr"

# 1. Dang ky thu muc Custom IP Repository va them Testbench AXI vao sim_1
set_property ip_repo_paths "$proj_dir/ip_repo" [current_project]
update_ip_catalog -rebuild

set tb_axi_dst "$proj_dir/game_ip.srcs/sim_1/new/tb_game_ip_axi.vhd"
file copy -force "$proj_dir/rtl_ip_src/tb_game_ip_axi.vhd" $tb_axi_dst
if {[llength [get_files -quiet $tb_axi_dst]] == 0} {
    add_files -fileset sim_1 -norecurse $tb_axi_dst
}

# Them file rang buoc chan XDC
set xdc_file "$proj_dir/game_ip.srcs/constrs_1/new/arty_a7_35_game.xdc"
if {[llength [get_files -quiet $xdc_file]] == 0} {
    add_files -fileset constrs_1 -norecurse $xdc_file
}

# 2. Xoa Block Design cu (neu co) va tao Block Design moi design_1
set old_wrapper [get_files -quiet *design_1_wrapper*]
if {[llength $old_wrapper] > 0} {
    remove_files $old_wrapper
}
set old_bd [get_files -quiet *design_1.bd*]
if {[llength $old_bd] > 0} {
    remove_files $old_bd
    file delete -force "$proj_dir/game_ip.srcs/sources_1/bd/design_1"
    file delete -force "$proj_dir/game_ip.gen/sources_1/bd/design_1"
}

create_bd_design "design_1"

# 2.1. Clocking Wizard 100 MHz tu sys_clock (E3) va reset Active-Low (C2 - CK_RST)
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

# 2.2. Vi xu ly mem MicroBlaze + 64KB Local BRAM + Debug Module MDM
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

# Dam bao Processor System Reset nhan tin hieu reset Active-Low tu chan reset (C2)
set_property -dict [list CONFIG.RESET_BOARD_INTERFACE {reset} CONFIG.USE_BOARD_FLOW {true}] [get_bd_cells rst_clk_wiz_1_100M]
if {[llength [get_bd_nets -quiet -of_objects [get_bd_pins rst_clk_wiz_1_100M/ext_reset_in]]] == 0} {
    connect_bd_net [get_bd_ports reset] [get_bd_pins rst_clk_wiz_1_100M/ext_reset_in]
}

# 2.3. AXI UARTLite (USB-UART A9/D10, 9600 baud chuan tren Arty A7)
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_uartlite:2.0 axi_uartlite_0
set_property -dict [list \
    CONFIG.UARTLITE_BOARD_INTERFACE {usb_uart} \
    CONFIG.C_BAUDRATE {9600} \
] [get_bd_cells axi_uartlite_0]

apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
    Clk_master {/clk_wiz_1/clk_out1 (100 MHz)} \
    Clk_slave {Auto} \
    Clk_xbar {Auto} \
    Master {/microblaze_0 (Periph)} \
    Slave {/axi_uartlite_0/S_AXI} \
    ddr_seg {Auto} \
    intc_ip {New AXI Interconnect} \
    master_apm {0} \
} [get_bd_intf_pins axi_uartlite_0/S_AXI]
apply_bd_automation -rule xilinx.com:bd_rule:board -config { Board_Interface {usb_uart ( USB UART ) } Manual_Source {Auto}} [get_bd_intf_pins axi_uartlite_0/UART]

# 2.4. AXI GPIO doc 4 Switch SW0..SW3 de chon muc do kho tren kit
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 axi_gpio_0
set_property -dict [list \
    CONFIG.GPIO_BOARD_INTERFACE {dip_switches_4bits} \
    CONFIG.USE_BOARD_FLOW {true} \
] [get_bd_cells axi_gpio_0]

apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
    Clk_master {/clk_wiz_1/clk_out1 (100 MHz)} \
    Clk_slave {Auto} \
    Clk_xbar {Auto} \
    Master {/microblaze_0 (Periph)} \
    Slave {/axi_gpio_0/S_AXI} \
    ddr_seg {Auto} \
    intc_ip {/microblaze_0_axi_periph} \
    master_apm {0} \
} [get_bd_intf_pins axi_gpio_0/S_AXI]
apply_bd_automation -rule xilinx.com:bd_rule:board -config { Board_Interface {dip_switches_4bits ( 4 Switches ) } Manual_Source {Auto}} [get_bd_intf_pins axi_gpio_0/GPIO]

# 2.5. Custom IP game_ip_0 (De 72 - Simon Game)
create_bd_cell -type ip -vlnv xilinx.com:user:game_ip:1.0 game_ip_0
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
    Clk_master {/clk_wiz_1/clk_out1 (100 MHz)} \
    Clk_slave {Auto} \
    Clk_xbar {Auto} \
    Master {/microblaze_0 (Periph)} \
    Slave {/game_ip_0/S00_AXI} \
    ddr_seg {Auto} \
    intc_ip {/microblaze_0_axi_periph} \
    master_apm {0} \
} [get_bd_intf_pins game_ip_0/S00_AXI]

# Dua cac cong ngoai vi cua game_ip_0 ra chan FPGA
create_bd_port -dir I -from 3  -to 0 btn_0
create_bd_port -dir O -from 3  -to 0 led_0
create_bd_port -dir O -from 11 -to 0 rgb_0

connect_bd_net [get_bd_ports btn_0] [get_bd_pins game_ip_0/btn_i]
connect_bd_net [get_bd_ports led_0] [get_bd_pins game_ip_0/led_o]
connect_bd_net [get_bd_ports rgb_0] [get_bd_pins game_ip_0/rgb_o]

# 3. Kiem tra Block Design, tao Wrapper va dat lam Top Module
assign_bd_address
regenerate_bd_layout
validate_bd_design
save_bd_design

set bd_file [get_files design_1.bd]
generate_target all $bd_file

set wrapper_path [make_wrapper -files $bd_file -top]
add_files -norecurse $wrapper_path
set_property top design_1_wrapper [current_fileset]
update_compile_order -fileset sources_1

# 4. Chay Synthesis, Implementation & Generate Bitstream
reset_run synth_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] != "100%"} {
    error "LOI: Synthesis that bai!"
}
puts ">>> SYNTHESIS HOAN TAT 100%!"

launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
    error "LOI: Implementation / Write Bitstream that bai!"
}
puts ">>> WRITE BITSTREAM HOAN TAT 100%!"

# 5. Xuat Hardware Platform (.xsa kem Bitstream) cho Vitis
open_run impl_1
write_hw_platform -fixed -include_bit -force -file "$proj_dir/design_1_wrapper.xsa"
puts "=== XUAT FILE XSA THANH CONG: $proj_dir/design_1_wrapper.xsa ==="

close_project
exit
