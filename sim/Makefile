SIM = iverilog
RUN = vvp

RTL = ../rtl/axi4_lite_slave.sv
TB = ../tb/tb_axi4_lite_slave.sv

OUT = simv
LOG = logs/simulation.log

.PHONY: all compile run wave clean

all: run

compile:
	mkdir -p logs
	$(SIM) -g2012 -s tb_axi4_lite_slave -o $(OUT) $(RTL) $(TB)

run: compile
	$(RUN) $(OUT) > $(LOG) 2>&1 || { cat $(LOG); exit 1; }
	cat $(LOG)

wave:
	gtkwave dump.vcd

clean:
	rm -f $(OUT) dump.vcd $(LOG)
