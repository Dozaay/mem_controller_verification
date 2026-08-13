module properties (
input logic clk,reset,
input logic [2:0] req,
input logic [2:0] done,
input logic [5:0] mstate,
input logic [1:0] accmodule,
input logic [5:0] ps
);

// id 1: Moore FSM
property p1_moore;
    @(posedge clk) disable iff(reset)
    $stable(ps) |-> ($stable(mstate) && $stable(accmodule));
endproperty

// id 2; one hot encoded fsm; assert property with onehot check on ps
property p2_onehot;
    @(posedge clk) disable iff(reset)
    ps != '0 |-> $onehot(ps);
endproperty

// id 3; asynchronous active high reset; assert property ps,accmodule, and mstate are 0 when reset is high
property p3_asynR ;
    @(posedge clk)
    reset |-> (mstate == '0 && ps == 6'b000001 && accmodule == 2'b00);
endproperty

// id 5: request line is asserted for one clk cycle 
property p5_reqm1;
    @(posedge clk) disable iff(reset)
    req[0] |=> !req[0];
endproperty

property p5_reqm2;
    @(posedge clk) disable iff(reset)
    req[1] |=> !req[1];
endproperty

property p5_reqm3;
    @(posedge clk) disable iff(reset)
    req[2] |=> !req[2];
endproperty

//id 7: M1 can interrupt other modules but only hold memory for 2 clock cycles. M1 can hold memory indefinetly if no interruptions are made
property p7a_m1int;
    @(posedge clk) disable iff(reset)
    $rose(ps == 6'b000100) |-> ##[1:2] !(ps inside {6'b000100, 6'b001000});
endproperty

//id 8: Modules 2 and 3 cannot interrupt other modules to get memory access
property p7b_p8_m1indef;
    @(posedge clk) disable iff(reset)
    (!done[0] && (req[2] || req[1]) && accmodule == 2'b01 && mstate == 6'b000010) |=> (accmodule == 2'b01);
endproperty

property p8_m1intcc1;
    @(posedge clk) disable iff(reset)
    (!done[0] && (req[2] || req[1]) && accmodule == 2'b01 && mstate == 6'b000100) |=> (accmodule == 2'b01);
endproperty

property p8_m2;
    @(posedge clk) disable iff(reset)
    (!done[1] && req[2] && !req[0] && accmodule == 2'b10 && mstate == 6'b010000) |=> (accmodule == 2'b10);
endproperty

property p8_m3;
    @(posedge clk) disable iff(reset)
    (!done[2] && req[1] && !req[0] && accmodule == 2'b11 && mstate == 6'b010000) |=> (accmodule == 2'b11);
endproperty

//id 12: A module may assert done while another asserts req in the same cycle
property p12_done_req_diff_modules;
    @(posedge clk) disable iff(reset)
    (done[0] && (req[1] || req[2])) ||
    (done[1] && (req[0] || req[2])) ||
    (done[2] && (req[0] || req[1]));
endproperty

// id 14; modules can never assert done/req lines simultaneously; assume property req and done are never not high at same time
property p14_reqdone_sync;
    @(posedge clk) disable iff(reset)
    (req & done) == '0;
endproperty


// assertions of properties I made 
a_moore: assert property (p1_moore);
a_onehot: assert property (p2_onehot);
a_asyncR: assert property (p3_asynR);
as_reqm1: assume property (p5_reqm1);
as_reqm2: assume property (p5_reqm2);
as_reqm3: assume property (p5_reqm3);
a_m1int: assert property (p7a_m1int);
a_m1id: assert property (p7b_p8_m1indef);
a_m1intcc1: assert property (p8_m1intcc1);
a_m2: assert property (p8_m2);
a_m3: assert property (p8_m3);
cover_p12: cover property (p12_done_req_diff_modules);
as_reqdone_sync: assume property (p14_reqdone_sync);

endmodule 
