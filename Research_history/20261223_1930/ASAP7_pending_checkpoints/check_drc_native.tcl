set_thread_count 2
read_db routed.odb
set_routing_layers -signal M2-M7 -clock M4-M7
drt::check_drc -output_file independent_drc.txt
exit
