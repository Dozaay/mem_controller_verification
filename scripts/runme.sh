#!/bin/sh
# check if work lib exist, else create it
if [ ! -d "work" ]; then
    echo "work lib does not exist"
    vlib work
fi

# compile design and tb
vlog +incdir+../tb ../tb/properties.sv ../rtl/controller.sv ../tb/tb.sv +fcover -cover sbcef +cover=f

# run cmd-line sim
vsim -voptargs="+acc" tb -c -coverage -do my.do +allcases
