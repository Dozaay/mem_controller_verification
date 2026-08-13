# Clear environment
clear -all

# Compile HDL files
analyze -sv ../tb/properties.sv ../tb/bind.sv ../rtl/controller.sv
elaborate -top mem_controller

clock clk
reset reset

#  SVA
prove -all
#  Cover Properties
cover -all

#  Report
report -all -file fpv_report.txt
report -coverage -all -file fpv_coverage.txt
