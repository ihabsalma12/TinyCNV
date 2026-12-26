# Records every signal of the finished circuit for SAIF, block by block. One request for everything
# (get_objects -r on the whole circuit) takes very long. Each block is entered first, because "name/*" does not work
# for names with special characters.
proc log_blocks {top} {
  set todo [list $top]; set blocks 0; set signals 0; set failed 0
  while {[llength $todo]} {
    set s [lindex $todo 0]; set todo [lrange $todo 1 end]
    current_scope $s
    incr blocks
    if {$blocks > 100000} { error "too many blocks" }
    set o [get_objects -quiet *]
    if {[llength $o]} {
      incr signals [llength $o]
      if {[catch {log_saif $o} msg]} { incr failed; if {$failed < 4} { puts "LOG_FAILED $s: $msg" } }
    }
    foreach c [get_scopes -quiet *] { lappend todo $c }
  }
  puts "LOGGED blocks=$blocks signals=$signals failed_blocks=$failed"
}
