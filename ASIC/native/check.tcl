set_thread_count 2
read_db carry1000.odb
set_routing_layers -signal metal2-metal8 -clock metal3-metal8
drt::check_drc -output_file supplemental_drc.txt
exit
