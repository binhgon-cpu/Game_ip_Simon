# =============================================================================
# Script : build_vitis_app.tcl
# Cong cu: Vitis XSCT 2022.2 (xsct.bat build_vitis_app.tcl)
# Mo ta  : Tao Vitis Platform tu design_1_wrapper.xsa, tao Application
#          "simon_game" voi driver rieng (game_ip_drv.h, game_ip_drv.c) + main.c
#          va bien dich ra file thuc thi simon_game.elf.
# =============================================================================

set ws_dir   "D:/Vivadoproject/game_ip"
set xsa_file "$ws_dir/design_1_wrapper.xsa"
set src_dir  "$ws_dir/vitis_src"

puts "=== KHOI TAO VITIS WORKSPACE TAI: $ws_dir ==="
setws $ws_dir

# Xoa project cu neu ton tai de build sach
catch { app remove "simon_game" }
catch { sysproj remove "simon_game_system" }
catch { platform remove "design_1_wrapper" }

# 1. Tao va build Hardware Platform tu XSA
platform create -name "design_1_wrapper" \
    -hw $xsa_file \
    -proc "microblaze_0" \
    -os "standalone" \
    -out $ws_dir

platform active "design_1_wrapper"
platform generate

# 2. Tao Application project cho MicroBlaze
app create -name "simon_game" \
    -platform "design_1_wrapper" \
    -domain "standalone_domain" \
    -template "Hello World"

# Xoa helloworld.c mac dinh, dua bo 3 file (.h rieng, .c rieng, main.c) vao src/
file delete -force "$ws_dir/simon_game/src/helloworld.c"
file copy -force "$src_dir/game_ip_drv.h" "$ws_dir/simon_game/src/game_ip_drv.h"
file copy -force "$src_dir/game_ip_drv.c" "$ws_dir/simon_game/src/game_ip_drv.c"
file copy -force "$src_dir/main.c"        "$ws_dir/simon_game/src/main.c"

# 3. Bien dich toan bo ung dung (.c -> .o -> simon_game.elf)
app build -name "simon_game"

if {[file exists "$ws_dir/simon_game/Debug/simon_game.elf"]} {
    puts "=== BIEN DICH VITIS ELF THANH CONG: $ws_dir/simon_game/Debug/simon_game.elf ==="
} else {
    error "LOI: Khong tim thay file simon_game.elf sau khi build!"
}
exit
