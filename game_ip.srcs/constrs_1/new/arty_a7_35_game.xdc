## ============================================================================
## File   : arty_a7_35_game.xdc
## Kit    : Digilent Arty A7-35T (xc7a35ticsg324-1L)
## Mo ta  : Gan chan cho ngoai vi cua Custom IP game_ip_0
##          (sys_clock, reset, usb_uart, dip_switches_4bits duoc gan tu Board)
## ============================================================================

set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]

## 4 Nut nhan vat ly BTN0..BTN3 (Active-High)
set_property -dict { PACKAGE_PIN D9  IOSTANDARD LVCMOS33 } [get_ports { btn_0[0] }]; # BTN0 (Do)
set_property -dict { PACKAGE_PIN C9  IOSTANDARD LVCMOS33 } [get_ports { btn_0[1] }]; # BTN1 (Xanh la)
set_property -dict { PACKAGE_PIN B9  IOSTANDARD LVCMOS33 } [get_ports { btn_0[2] }]; # BTN2 (Xanh duong)
set_property -dict { PACKAGE_PIN B8  IOSTANDARD LVCMOS33 } [get_ports { btn_0[3] }]; # BTN3 (Vang)

## 4 LED don xanh LD4..LD7
set_property -dict { PACKAGE_PIN H5  IOSTANDARD LVCMOS33 } [get_ports { led_0[0] }]; # LD4
set_property -dict { PACKAGE_PIN J5  IOSTANDARD LVCMOS33 } [get_ports { led_0[1] }]; # LD5
set_property -dict { PACKAGE_PIN T9  IOSTANDARD LVCMOS33 } [get_ports { led_0[2] }]; # LD6
set_property -dict { PACKAGE_PIN T10 IOSTANDARD LVCMOS33 } [get_ports { led_0[3] }]; # LD7

## 4 LED RGB LD0..LD3 (Thu tu moi cum: [0]=Blue, [1]=Green, [2]=Red)
# LD0 (Canh BTN0 -> Hien thi mau DO)
set_property -dict { PACKAGE_PIN E1  IOSTANDARD LVCMOS33 } [get_ports { rgb_0[0] }]; # LD0_B
set_property -dict { PACKAGE_PIN F6  IOSTANDARD LVCMOS33 } [get_ports { rgb_0[1] }]; # LD0_G
set_property -dict { PACKAGE_PIN G6  IOSTANDARD LVCMOS33 } [get_ports { rgb_0[2] }]; # LD0_R

# LD1 (Canh BTN1 -> Hien thi mau XANH LA)
set_property -dict { PACKAGE_PIN G4  IOSTANDARD LVCMOS33 } [get_ports { rgb_0[3] }]; # LD1_B
set_property -dict { PACKAGE_PIN J4  IOSTANDARD LVCMOS33 } [get_ports { rgb_0[4] }]; # LD1_G
set_property -dict { PACKAGE_PIN G3  IOSTANDARD LVCMOS33 } [get_ports { rgb_0[5] }]; # LD1_R

# LD2 (Canh BTN2 -> Hien thi mau XANH DUONG)
set_property -dict { PACKAGE_PIN H4  IOSTANDARD LVCMOS33 } [get_ports { rgb_0[6] }]; # LD2_B
set_property -dict { PACKAGE_PIN J2  IOSTANDARD LVCMOS33 } [get_ports { rgb_0[7] }]; # LD2_G
set_property -dict { PACKAGE_PIN J3  IOSTANDARD LVCMOS33 } [get_ports { rgb_0[8] }]; # LD2_R

# LD3 (Canh BTN3 -> Hien thi mau VANG = R+G)
set_property -dict { PACKAGE_PIN K2  IOSTANDARD LVCMOS33 } [get_ports { rgb_0[9]  }]; # LD3_B
set_property -dict { PACKAGE_PIN H6  IOSTANDARD LVCMOS33 } [get_ports { rgb_0[10] }]; # LD3_G
set_property -dict { PACKAGE_PIN K1  IOSTANDARD LVCMOS33 } [get_ports { rgb_0[11] }]; # LD3_R
