# OpenROAD-flow-scripts (ORFS) configuration for SkyWater 130nm (sky130hd)
# Use inside WSL2 / Docker OpenROAD-flow-scripts:
#   make DESIGN_CONFIG=/path/to/openroad/config.mk

export DESIGN_NAME = noc_router
export PLATFORM    = sky130hd

export VERILOG_FILES = \
    $(DESIGN_HOME)/src/noc_router/vc_fifo.v \
    $(DESIGN_HOME)/src/noc_router/xy_route.v \
    $(DESIGN_HOME)/src/noc_router/noc_arbiter.v \
    $(DESIGN_HOME)/src/noc_router/noc_router.v

export SDC_FILE = $(dir $(abspath $(lastword $(MAKEFILE_LIST))))constraint.sdc

# Floorplan & density settings for clean placement and routing
export CORE_UTILIZATION = 45
export PLACE_DENSITY    = 0.55
export TNS_END_PERCENT  = 100
