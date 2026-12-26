# =============================================================================
# Script : package_game_ip.tcl
# Mo ta  : Tao va dong goi Custom AXI4-Lite IP (xilinx.com:user:game_ip:1.0)
#          bang VHDL tren Vivado 2022.2, kem BSP driver cho Vitis.
# =============================================================================

set proj_root "D:/Vivadoproject/game_ip"
set repo_dir  "$proj_root/ip_repo"
set ip_dir    "$repo_dir/game_ip_1_0"
set src_dir   "$proj_root/rtl_ip_src"

file mkdir $repo_dir

# 1. Dung wizard create_peripheral de sinh khung chuan Xilinx + BSP drivers
create_project -in_memory -part xc7a35ticsg324-1L
set_property target_language VHDL [current_project]

set periph [create_peripheral xilinx.com user game_ip 1.0 -dir $repo_dir]
add_peripheral_interface S00_AXI -interface_mode slave -axi_type lite $periph
set_property VALUE 8 [ipx::get_bus_parameters WIZ_NUM_REG -of_objects [ipx::get_bus_interfaces S00_AXI -of_objects $periph]]
generate_peripheral -driver $periph
write_peripheral $periph
close_project

# 2. Chep 3 file VHDL hoan chinh vao thu muc hdl cua IP
file copy -force "$src_dir/game_core.vhd"           "$ip_dir/hdl/game_core.vhd"
file copy -force "$src_dir/game_ip_v1_0_S00_AXI.vhd" "$ip_dir/hdl/game_ip_v1_0_S00_AXI.vhd"
file copy -force "$src_dir/game_ip_v1_0.vhd"        "$ip_dir/hdl/game_ip_v1_0.vhd"

# 3. Mo Edit IP project de cap nhat file groups, ports, generics va kiem tra integrity
ipx::edit_ip_in_project -upgrade true -name edit_game_ip_v1_0 -directory $repo_dir "$ip_dir/component.xml"
update_compile_order -fileset sources_1
add_files -norecurse "$ip_dir/hdl/game_core.vhd"
update_compile_order -fileset sources_1

set core [ipx::current_core]
set_property display_name "Simon Game IP (De 72)" $core
set_property description  "Tro choi Simon sinh chuoi mau va kiem tra nguoi choi nhap qua AXI4-Lite" $core

ipx::merge_project_changes files $core
ipx::merge_project_changes hdl_parameters $core
ipx::merge_project_changes ports $core

set_property core_revision 2 $core
ipx::create_xgui_files $core
ipx::update_checksums $core
ipx::check_integrity -quiet $core
ipx::save_core $core

# Kiem tra synthesis cua IP doc lap de dam bao 0 loi
synth_design -top game_ip_v1_0 -part xc7a35ticsg324-1L -mode out_of_context
puts "=== PACKAGE & SYNTHESIS CHECK GAME_IP_V1_0 THANH CONG ==="

close_project
exit
