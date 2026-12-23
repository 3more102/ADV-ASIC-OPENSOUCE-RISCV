set_thread_count 1
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db /tmp/RISCV_DATA_PACKAGE/ASIC/nangate45_filled_2011/carry1000.odb
set b [ord::get_db_block]
add_global_connection -net VDD -inst_pattern {.*} -pin_pattern {^VDD$} -power
add_global_connection -net VSS -inst_pattern {.*} -pin_pattern {^VSS$} -ground
global_connect
set_voltage_domain -name CORE -power VDD -ground VSS
define_pdn_grid -name core_grid -voltage_domains CORE -pins {metal9}
add_pdn_stripe -grid core_grid -layer metal1 -width 0.17 -followpins
add_pdn_stripe -grid core_grid -layer metal8 -width 0.8 -pitch 28 -offset 4
add_pdn_stripe -grid core_grid -layer metal9 -width 1.6 -pitch 35 -offset 4
add_pdn_connect -grid core_grid -layers {metal1 metal8}
add_pdn_connect -grid core_grid -layers {metal8 metal9}
pdngen
check_power_grid -net VDD
check_power_grid -net VSS
write_db pdn.odb
write_def pdn.def
set_routing_layers -signal metal2-metal8 -clock metal3-metal8
drt::check_drc -output_file supplemental_drc.txt
exit
