# Only dummy CTS cells with no output net and no architectural data connections.
foreach n {clkload2 clkload75 clkload80 clkload81 clkload83 clkload85 clkload87} {
 set i [$b findInst $n]; if {$i eq "NULL"} {error "missing dummy load $n"}
 set a [$i findITerm A];set y [$i findITerm Y];set net [$a getNet]
 if {$net eq "NULL" || [$y getNet] ne "NULL"} {error "load not dummy $n"}
 set distinct 0
 foreach it [$i getITerms] {if {[$it getNet] ne "NULL"} {incr distinct}}
 if {$distinct!=1} {error "unexpected connected port $n"}
 dict set affected [$net getName] $net
 puts "REMOVE_CTS_DUMMY $n [[$i getMaster] getName] [$net getName]"
 odb::dbInst_destroy $i
}
