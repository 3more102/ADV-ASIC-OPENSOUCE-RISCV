set_thread_count 2
set platform $::env(PLATFORM)
read_liberty $platform/lib/NangateOpenCellLibrary_typical.lib
read_db carry1000.odb
read_sdc ../flow.sdc
source $platform/setRC.tcl
read_spef carry1000.spef
set_propagated_clock [all_clocks]
help set_power_activity
help report_power
set_power_activity -global -activity 0.1 -duty 0.5
report_power
exit
