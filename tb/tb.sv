// `timescale 1ns/1ns

// crv.sv
`include "crv.svh"

module tb();

  logic [2:0] req; 
  logic [2:0] done;
  logic clk, rst;  // Input signals to the DUT.

  logic [5:0] mstate; 
  logic [1:0] accmodule;
  integer nb_interrupts;

// module instantiation 
  mem_controller iDUT(.req(req), .done(done), .reset(rst), .clk(clk), .mstate(mstate), .accmodule(accmodule), .nb_interrupts(nb_interrupts));

  parameter PERIOD = 20;
  always #(PERIOD/2) clk = ~clk;

  // crv instantiation
  controller crv = new();

  // covergroup.svh
  `include "covergroups.svh"

  // instantiate covergroups
  priority_cg id5_cg = new();
  m1_cg id7_cg = new();
  tie_cg id10_cg = new();
  mstate_cg id17_a_cg = new();
  accmodule_cg id17_b_cg = new();
  nbinterrupts_cg id17_c_cg = new();

initial begin
  $urandom(42);
  crv.srandom(42);
  clk = 0;
  rst = 1;
  req = 3'b000;
  done = 3'b000;

  # PERIOD rst = 0;

// using CRV to provide random stimuli
  repeat(100000) begin 
    @(negedge clk);
    crv.prev_req = req;
    crv.randomize();
    req = crv.req;
    done = crv.done;
    @(posedge clk);
    #(PERIOD/2);
  end

  if ($test$plusargs("allcases")) begin
    // M1_INTC1-> IDLE
    @(negedge clk);rst = 1;
    @(posedge clk); #1; rst = 0;
    req = 3'b010; done = 3'b000; @(posedge clk); // M2 
    req = 3'b001; done = 3'b000; @(posedge clk); // M1 interrupts
    req = 3'b000; done = 3'b001; @(posedge clk); // done[M1], no req -> IDLE
    done = 3'b000; @(posedge clk);

    // M1_INTC1-> M2M3
    @(negedge clk);rst = 1;
    @(posedge clk); #1; rst = 0;
    req = 3'b010; done = 3'b000; @(posedge clk); // M2 
    req = 3'b001; done = 3'b000; @(posedge clk); // M1 interrupts
    req = 3'b010; done = 3'b001; @(posedge clk); // done[M1], req[M2] -> M2M3_C1
    done = 3'b000; @(posedge clk);
    end

  req = 3'b000; done = 3'b000;
  #PERIOD rst = 1'b1;
  #PERIOD rst = 1'b0;
  # 20 $dumpflush;
  $stop;

end

initial begin
  $dumpfile("test.vcd");
  $dumpvars(1, tb);
end
endmodule
