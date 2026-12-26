# =============================================================================
# Script : finalize_package_ip.tcl
# Mo ta  : Cap nhat 3 file VHDL vao IP game_ip_1_0, merge ports/generics,
#          save component.xml va chay synth_design kiem tra OOC.
# =============================================================================

set proj_root "D:/Vivadoproject/game_ip"
set repo_dir  "$proj_root/ip_repo"
set ip_dir    "$repo_dir/game_ip_1_0"
set src_dir   "$proj_root/rtl_ip_src"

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
add_files -norecurse "$ip_dir/hdl/game_core.vhd"
update_compile_order -fileset sources_1

# Them luon testbench AXI4-Lite vao Edit IP project de co the mo xem song ngay
add_files -fileset sim_1 -norecurse "$src_dir/tb_game_ip_axi.vhd"
set_property top tb_game_ip_axi [get_filesets sim_1]
update_compile_order -fileset sim_1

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

# Kiem tra synthesis OOC cua IP
synth_design -top game_ip_v1_0 -part xc7a35ticsg324-1L -mode out_of_context
puts "=== PACKAGE & SYNTHESIS CHECK GAME_IP_V1_0 THANH CONG ==="

close_project
exit
