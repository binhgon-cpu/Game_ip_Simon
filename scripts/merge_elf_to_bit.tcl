# =============================================================================
# Script : merge_elf_to_bit.tcl
# Mo ta  : Nhung file phan mem simon_game.elf truc tiep vao BRAM cua MicroBlaze
#          va xuat ra file bitstream all-in-one: simon_game_ready_to_flash.bit
#          (Chi can nap 1 file .bit nay qua Vivado Hardware Manager la chay ngay!)
# =============================================================================

set proj_dir "D:/Vivadoproject/game_ip"
set elf_file "$proj_dir/simon_game/Debug/simon_game.elf"
set out_bit  "$proj_dir/simon_game_ready_to_flash.bit"

open_project "$proj_dir/game_ip.xpr"
add_files -fileset sources_1 -norecurse $elf_file
set_property SCOPED_TO_REF design_1 [get_files -all -of_objects [get_fileset sources_1] $elf_file]
set_property SCOPED_TO_CELLS { microblaze_0 } [get_files -all -of_objects [get_fileset sources_1] $elf_file]

open_run impl_1
write_bitstream -force $out_bit
puts "=== TAO BITSTREAM NHUNG SAN PHAN MEM THANH CONG: $out_bit ==="

close_project
exit
