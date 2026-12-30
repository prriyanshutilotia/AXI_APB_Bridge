`ifndef APB_MON_SV
    `define APB_MON_SV

`include "uvm_macros.svh"
import uvm_pkg::*;
`include "axi_apb_sequence_item.sv"

class apb_mon extends uvm_monitor;
    `uvm_component_utils(apb_mon)

    virtual axi_apb_intf vif;
    uvm_analysis_port#(axi_apb_sequence_item) ap;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if(!uvm_config_db#(virtual axi_apb_intf)::get(this,"","vif",vif))
            `uvm_fatal("NOVIF","virtual interface not found")

        ap = new("ap", this);
    endfunction

    task run_phase(uvm_phase phase);
        int wait_count;
        logic [3:0]  paddr_reg;
        logic        pwrite_reg;
        logic [31:0] pwdata_reg;
	logic [3:0]  pstrb_reg;

        forever begin
            axi_apb_sequence_item txn;

            do @(vif.monitor_cb); while (!(vif.monitor_cb.psel && !vif.monitor_cb.penable));

            paddr_reg  = vif.monitor_cb.paddr;
            pwrite_reg = vif.monitor_cb.pwrite;
            pwdata_reg = vif.monitor_cb.pwdata;
            pstrb_reg  = vif.monitor_cb.pstrb;
            wait_count = 0;

            // Count only access cycles with PREADY low, then sample the response.
            do begin
                @(vif.monitor_cb);
                if (vif.monitor_cb.psel && vif.monitor_cb.penable && !vif.monitor_cb.pready)
                    wait_count++;
            end while (!(vif.monitor_cb.psel && vif.monitor_cb.penable && vif.monitor_cb.pready));

			txn = axi_apb_sequence_item::type_id::create("txn"); // Build one observed APB transaction.

            txn.addr            = paddr_reg;
            txn.axi_resp        = {1'b0, vif.monitor_cb.pslverr};
            txn.apb_wait_cycles = wait_count;
            txn.apb_pslverr     = vif.monitor_cb.pslverr;

            if(pwrite_reg) begin
                txn.txn_type = axi_apb_sequence_item::AXI_WRITE;
                txn.wdata    = pwdata_reg;
		txn.pstrb    = pstrb_reg;
            end
            else begin
                txn.txn_type = axi_apb_sequence_item::AXI_READ;
                txn.rdata    = vif.monitor_cb.prdata;
            end

			ap.write(txn); // Send APB transaction to the matching scoreboard input.
        end
    endtask

endclass

`endif
