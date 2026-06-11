set script_dir [file dirname [file normalize [info script]]]
set repo_root [file normalize [file join $script_dir ..]]
set project_dir [file join $script_dir rv32i_pipeline]

create_project rv32i_pipeline $project_dir -part xc7a35tcpg236-1 -force

set rtl_files [list \
  [file join $repo_root rtl rv32i_pkg.sv] \
  [file join $repo_root rtl alu.sv] \
  [file join $repo_root rtl alu_control.sv] \
  [file join $repo_root rtl branch_unit.sv] \
  [file join $repo_root rtl control_unit.sv] \
  [file join $repo_root rtl forwarding_unit.sv] \
  [file join $repo_root rtl hazard_unit.sv] \
  [file join $repo_root rtl imm_gen.sv] \
  [file join $repo_root rtl reg_file.sv] \
  [file join $repo_root rtl riscv_core.sv] \
]

add_files -fileset sources_1 $rtl_files
set_property file_type SystemVerilog [get_files *.sv]
set_property top riscv_core [current_fileset]
update_compile_order -fileset sources_1

puts "Created Vivado project at $project_dir"
