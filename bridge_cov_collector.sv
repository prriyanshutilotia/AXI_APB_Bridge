module bridge_cov_collector(axi_apb_intf vif);
  int wait_cycles;
  // Count stalled access cycles. Sample the count when the transfer completes.
  always @(posedge vif.clk or negedge vif.resetn) begin
    if (!vif.resetn) wait_cycles <= 0;
    else if (vif.psel && vif.penable && !vif.pready) wait_cycles <= wait_cycles + 1;
    else if (!vif.psel || (vif.penable && vif.pready)) wait_cycles <= 0;
  end
  covergroup bridge_cg @(posedge vif.clk);
    option.per_instance = 1;
    cp_kind: coverpoint {vif.awvalid && vif.awready, vif.wvalid && vif.wready,
                         vif.arvalid && vif.arready} iff (vif.resetn) {
      bins write_addr = {3'b100}; bins write_data = {3'b010};
      bins read_addr  = {3'b001};
      bins write_both = {3'b110};
    }
    cp_addr: coverpoint vif.paddr iff (vif.psel && vif.penable && vif.pready) {
      bins legal[] = {[0:14]}; bins error = {15};
    }
    cp_write: coverpoint vif.pwrite iff (vif.psel && vif.penable && vif.pready);
    cp_wait: coverpoint wait_cycles iff (vif.psel && vif.penable && vif.pready) {
      // The registered RAM adds one access cycle before PREADY is observed.
      bins wait_1 = {1}; bins wait_2 = {2}; bins wait_3 = {3}; bins wait_4 = {4};
    }
    cp_b_stall: coverpoint (vif.bvalid && !vif.bready) iff (vif.resetn);
    cp_r_stall: coverpoint (vif.rvalid && !vif.rready) iff (vif.resetn);
    cp_strb: coverpoint vif.pstrb iff (vif.psel && vif.penable && vif.pready && vif.pwrite) {
      bins byte_en[] = {[0:15]};
    }
    cross cp_write, cp_addr;
  endgroup
  bridge_cg cg = new;
endmodule
