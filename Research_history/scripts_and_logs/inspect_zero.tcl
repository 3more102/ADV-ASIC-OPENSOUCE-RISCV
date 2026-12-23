read_db common.odb
set blk [ord::get_db_block]
foreach net [$blk getNets] {
 set name [$net getName]
 if {[$net getSigType] eq "GROUND" || [$net getSigType] eq "POWER" || $name eq "zero_"} {
  puts "NET $name type=[$net getSigType] ITerms=[llength [$net getITerms]] BTerms=[llength [$net getBTerms]]"
  foreach it [$net getITerms] { puts "  [[$it getInst] getName]/[[$it getMTerm] getName]" }
  foreach bt [$net getBTerms] { puts "  BTERM [$bt getName]" }
 }
}
exit
