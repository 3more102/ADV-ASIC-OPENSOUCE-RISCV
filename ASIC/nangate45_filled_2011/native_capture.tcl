read_liberty $::env(PLATFORM)/lib/NangateOpenCellLibrary_typical.lib
read_db carry1000.odb
save_image -area {0 0 250 250} -width 1600 openroad_native_route.png
save_image -area {90 90 125 125} -width 1200 openroad_native_detail.png
exit
