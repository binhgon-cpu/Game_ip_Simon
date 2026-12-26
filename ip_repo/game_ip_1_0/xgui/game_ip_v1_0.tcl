# Definitional proc to organize widgets for parameters.
proc init_gui { IPINST } {
  ipgui::add_param $IPINST -name "Component_Name"
  #Adding Page
  set Page_0 [ipgui::add_page $IPINST -name "Page 0"]
  ipgui::add_param $IPINST -name "C_S00_AXI_DATA_WIDTH" -parent ${Page_0} -widget comboBox
  ipgui::add_param $IPINST -name "C_S00_AXI_ADDR_WIDTH" -parent ${Page_0}
  ipgui::add_param $IPINST -name "C_S00_AXI_BASEADDR" -parent ${Page_0}
  ipgui::add_param $IPINST -name "C_S00_AXI_HIGHADDR" -parent ${Page_0}


}

proc update_PARAM_VALUE.G_BTN_ACTIVE_LOW { PARAM_VALUE.G_BTN_ACTIVE_LOW } {
	# Procedure called to update G_BTN_ACTIVE_LOW when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.G_BTN_ACTIVE_LOW { PARAM_VALUE.G_BTN_ACTIVE_LOW } {
	# Procedure called to validate G_BTN_ACTIVE_LOW
	return true
}

proc update_PARAM_VALUE.G_CLKS_PER_MS { PARAM_VALUE.G_CLKS_PER_MS } {
	# Procedure called to update G_CLKS_PER_MS when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.G_CLKS_PER_MS { PARAM_VALUE.G_CLKS_PER_MS } {
	# Procedure called to validate G_CLKS_PER_MS
	return true
}

proc update_PARAM_VALUE.G_DEBOUNCE_MS { PARAM_VALUE.G_DEBOUNCE_MS } {
	# Procedure called to update G_DEBOUNCE_MS when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.G_DEBOUNCE_MS { PARAM_VALUE.G_DEBOUNCE_MS } {
	# Procedure called to validate G_DEBOUNCE_MS
	return true
}

proc update_PARAM_VALUE.G_DEFAULT_GAP_MS { PARAM_VALUE.G_DEFAULT_GAP_MS } {
	# Procedure called to update G_DEFAULT_GAP_MS when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.G_DEFAULT_GAP_MS { PARAM_VALUE.G_DEFAULT_GAP_MS } {
	# Procedure called to validate G_DEFAULT_GAP_MS
	return true
}

proc update_PARAM_VALUE.G_DEFAULT_SHOW_MS { PARAM_VALUE.G_DEFAULT_SHOW_MS } {
	# Procedure called to update G_DEFAULT_SHOW_MS when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.G_DEFAULT_SHOW_MS { PARAM_VALUE.G_DEFAULT_SHOW_MS } {
	# Procedure called to validate G_DEFAULT_SHOW_MS
	return true
}

proc update_PARAM_VALUE.G_MAX_SEQ_LEN { PARAM_VALUE.G_MAX_SEQ_LEN } {
	# Procedure called to update G_MAX_SEQ_LEN when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.G_MAX_SEQ_LEN { PARAM_VALUE.G_MAX_SEQ_LEN } {
	# Procedure called to validate G_MAX_SEQ_LEN
	return true
}

proc update_PARAM_VALUE.C_S00_AXI_DATA_WIDTH { PARAM_VALUE.C_S00_AXI_DATA_WIDTH } {
	# Procedure called to update C_S00_AXI_DATA_WIDTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.C_S00_AXI_DATA_WIDTH { PARAM_VALUE.C_S00_AXI_DATA_WIDTH } {
	# Procedure called to validate C_S00_AXI_DATA_WIDTH
	return true
}

proc update_PARAM_VALUE.C_S00_AXI_ADDR_WIDTH { PARAM_VALUE.C_S00_AXI_ADDR_WIDTH } {
	# Procedure called to update C_S00_AXI_ADDR_WIDTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.C_S00_AXI_ADDR_WIDTH { PARAM_VALUE.C_S00_AXI_ADDR_WIDTH } {
	# Procedure called to validate C_S00_AXI_ADDR_WIDTH
	return true
}

proc update_PARAM_VALUE.C_S00_AXI_BASEADDR { PARAM_VALUE.C_S00_AXI_BASEADDR } {
	# Procedure called to update C_S00_AXI_BASEADDR when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.C_S00_AXI_BASEADDR { PARAM_VALUE.C_S00_AXI_BASEADDR } {
	# Procedure called to validate C_S00_AXI_BASEADDR
	return true
}

proc update_PARAM_VALUE.C_S00_AXI_HIGHADDR { PARAM_VALUE.C_S00_AXI_HIGHADDR } {
	# Procedure called to update C_S00_AXI_HIGHADDR when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.C_S00_AXI_HIGHADDR { PARAM_VALUE.C_S00_AXI_HIGHADDR } {
	# Procedure called to validate C_S00_AXI_HIGHADDR
	return true
}


proc update_MODELPARAM_VALUE.C_S00_AXI_DATA_WIDTH { MODELPARAM_VALUE.C_S00_AXI_DATA_WIDTH PARAM_VALUE.C_S00_AXI_DATA_WIDTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.C_S00_AXI_DATA_WIDTH}] ${MODELPARAM_VALUE.C_S00_AXI_DATA_WIDTH}
}

proc update_MODELPARAM_VALUE.C_S00_AXI_ADDR_WIDTH { MODELPARAM_VALUE.C_S00_AXI_ADDR_WIDTH PARAM_VALUE.C_S00_AXI_ADDR_WIDTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.C_S00_AXI_ADDR_WIDTH}] ${MODELPARAM_VALUE.C_S00_AXI_ADDR_WIDTH}
}

proc update_MODELPARAM_VALUE.G_CLKS_PER_MS { MODELPARAM_VALUE.G_CLKS_PER_MS PARAM_VALUE.G_CLKS_PER_MS } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.G_CLKS_PER_MS}] ${MODELPARAM_VALUE.G_CLKS_PER_MS}
}

proc update_MODELPARAM_VALUE.G_DEBOUNCE_MS { MODELPARAM_VALUE.G_DEBOUNCE_MS PARAM_VALUE.G_DEBOUNCE_MS } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.G_DEBOUNCE_MS}] ${MODELPARAM_VALUE.G_DEBOUNCE_MS}
}

proc update_MODELPARAM_VALUE.G_MAX_SEQ_LEN { MODELPARAM_VALUE.G_MAX_SEQ_LEN PARAM_VALUE.G_MAX_SEQ_LEN } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.G_MAX_SEQ_LEN}] ${MODELPARAM_VALUE.G_MAX_SEQ_LEN}
}

proc update_MODELPARAM_VALUE.G_DEFAULT_SHOW_MS { MODELPARAM_VALUE.G_DEFAULT_SHOW_MS PARAM_VALUE.G_DEFAULT_SHOW_MS } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.G_DEFAULT_SHOW_MS}] ${MODELPARAM_VALUE.G_DEFAULT_SHOW_MS}
}

proc update_MODELPARAM_VALUE.G_DEFAULT_GAP_MS { MODELPARAM_VALUE.G_DEFAULT_GAP_MS PARAM_VALUE.G_DEFAULT_GAP_MS } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.G_DEFAULT_GAP_MS}] ${MODELPARAM_VALUE.G_DEFAULT_GAP_MS}
}

proc update_MODELPARAM_VALUE.G_BTN_ACTIVE_LOW { MODELPARAM_VALUE.G_BTN_ACTIVE_LOW PARAM_VALUE.G_BTN_ACTIVE_LOW } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.G_BTN_ACTIVE_LOW}] ${MODELPARAM_VALUE.G_BTN_ACTIVE_LOW}
}

