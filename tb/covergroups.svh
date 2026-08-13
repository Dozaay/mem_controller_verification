logic [2:0] req_p;
logic [5:0] ps_p, ns_p;

always @(posedge clk) begin
    req_p <= req;
    ps_p <= iDUT.ps;
    ns_p <= iDUT.ns;
end



// Funtional coverage 

// requirnment 4: check priotiy between modules 
covergroup priority_cg @(posedge clk iff (ps_p == 6'b000001 && iDUT.ps != 6'b000001));
    req_cp: coverpoint req_p iff (req_p != 3'b000){
        bins m1_req = {3'b001, 3'b011, 3'b101, 3'b111};
        bins m2_req = {3'b010};
        bins m3_req = {3'b100};
        bins m2m3_req = {3'b110};
    }
    accmodule_cp: coverpoint accmodule iff (req_p != 3'b000){
        bins m1 = {2'b01};
        bins m2 = {2'b10};
        bins m3 = {2'b11};
        ignore_bins none = {2'b00};
    }
    m1_x: cross req_cp, accmodule_cp{
        bins m1 = binsof(req_cp.m1_req) && binsof(accmodule_cp.m1);
    
        illegal_bins bad_m1 = binsof(accmodule_cp.m1) && (binsof(req_cp.m2_req) || 
            binsof(req_cp.m3_req) || binsof(req_cp.m2m3_req)) || (binsof(accmodule_cp.m2) && 
            binsof(req_cp.m3_req)) || (binsof(accmodule_cp.m3) && binsof(req_cp.m2_req));

        illegal_bins m1_priority_violated = binsof(req_cp.m1_req) &&
           (binsof(accmodule_cp.m2) || binsof(accmodule_cp.m3));
    }

    m2_x: cross req_cp, accmodule_cp {
        bins m2 = binsof(accmodule_cp.m2) && (binsof(req_cp.m2_req) || binsof(req_cp.m2m3_req));

        illegal_bins bad_m2 = binsof(accmodule_cp.m2) && (binsof(req_cp.m3_req) || 
            binsof(req_cp.m1_req) ||(binsof(req_cp.m2m3_req) && binsof(accmodule_cp.m3))) ||
            (binsof(accmodule_cp.m1) && (binsof(req_cp.m2m3_req) || binsof(req_cp.m3_req))) ;

        illegal_bins m2_lost_uncontested = binsof(req_cp.m2_req) && 
            (binsof(accmodule_cp.m1) || binsof(accmodule_cp.m3));

        ignore_bins m1_req_m3 = binsof(req_cp.m1_req) && binsof(accmodule_cp.m3);
    }
    m3_x: cross req_cp, accmodule_cp {
        bins m3 = binsof(accmodule_cp.m3) &&
        (binsof(req_cp.m3_req) || binsof(req_cp.m2m3_req));

        illegal_bins bad_m3 = binsof(accmodule_cp.m3) && (binsof(req_cp.m2_req) || 
            binsof(req_cp.m1_req) || (binsof(req_cp.m2m3_req) && binsof(accmodule_cp.m2))) ||
            (binsof(accmodule_cp.m1) && (binsof(req_cp.m2m3_req) || binsof(req_cp.m2_req))) ;

        illegal_bins m3_lost_uncontested = binsof(req_cp.m3_req) && 
            (binsof(accmodule_cp.m1) || binsof(accmodule_cp.m2));

        ignore_bins m1_req_m2 = binsof(req_cp.m1_req) && binsof(accmodule_cp.m2);
    }
endgroup: priority_cg

// requirnment 7: M1 can interrupt other modules and hold memory for 2 clock cycles
// M1 can hold memory indefinitely until done is requested if no interruptions are made
covergroup m1_cg @(posedge clk);
    // previously we covered priority check meaning we saw inturrpuptions but never confirmed 2 clock cyle requirnment   
   
    ps_trans_cp: coverpoint iDUT.ps{
        // expected transitions
        // M1-> M1C1
        // M1C2->IDLE
        // M2M3 -> M1_INTC1-
        // M1INTC2->IDLE

        // M2 or M3 (CC1 and CC2)-> M1INTC1
        bins m2m3c1_int = (6'b010000 => 6'b000100);         
        bins m2m3c2_int = (6'b100000 => 6'b000100);

        // M2 or M3 -> IDLE
        bins m2m3c1_IDLE = (6'b010000 => 6'b000001);         
        bins m2m3c2_IDLE = (6'b100000 => 6'b000001);

        //M2 or M3 (CC1 and CC2) -> M2 or M3 (CC1)
        bins m2m3c1_m2m3c1 = (6'b010000 => 6'b010000);         
        bins m2m3c2_m2m3c1 = (6'b100000 => 6'b010000);

// -----

        // M1INTC1 -> M1INTC2
        bins m1intc1_m1intc2 = (6'b000100 => 6'b001000);

        // M1INTC1 -> M2 or M3 
        bins m1intc1_m2m3 = (6'b000100 => 6'b010000);

        // M1INTC1 -> IDLE
        bins m1intc1_IDLE = (6'b000100 => 6'b000001);

//-----

        // M1INTC2 -> IDLE
        bins m1intc2_IDLE = (6'b001000 => 6'b000001);

        // M1INTC2 -> M2 or M3
        bins m1intc2_m2m3 = (6'b001000 => 6'b010000);

        // M1STATE -> M1STATE
        bins m1_m1 = (6'b000010 => 6'b000010);

        // M1STATE -> IDLE
        bins m1_IDLE = (6'b000010 => 6'b000001);

        //M1_STATE -> m2 or m3
        bins m1_m2m3 = (6'b000010 => 6'b010000);

            }
endgroup:m1_cg 

// requirnment 10: M2 & M3 req at the same time, the controller grants memory to M2 initialy then alternates
covergroup tie_cg @(posedge clk iff (req_p==3'b110 && ns_p ==6'b010000 && ps_p !=6'b010000));
    m2m3_tie_cp: coverpoint accmodule {
        bins m2_access = {2'b10};
        bins m3_access = {2'b11};
        bins alt_m2_m3 = (2'b10 => 2'b11);
        bins alt_m3_m2 = (2'b11 => 2'b10);
        illegal_bins tran_m3_m3 = (2'b11 => 2'b11);
        illegal_bins tran_m2_m2 = (2'b10 => 2'b10);
    }
endgroup: tie_cg

// requirnment 17: implement mstate to check current memory module,
//                 implement accmodule to indicate the current state.
//                 implement nbinterrupts to indicated times M2 or M3 have been interrupted
covergroup mstate_cg @(posedge clk);
    mstate_cp: coverpoint mstate {
	    bins IDLE = {6'b000001};
	    bins M1_STATE = {6'b000010};
	    bins M1_INTC1 = {6'b000100}; 
	    bins M1_INTC2 = {6'b001000}; 
	    bins M2M3_C1 = {6'b010000};
	    bins M2M3_C2 = {6'b100000};
        } endgroup: mstate_cg 
    
covergroup accmodule_cg @(posedge clk);
    accmodule_cp: coverpoint accmodule{
        bins m1 = {2'b01};
        bins m2 = {2'b10};
        bins m3 = {2'b11};
        ignore_bins none = {2'b00};
    } endgroup: accmodule_cg

covergroup nbinterrupts_cg @(posedge clk);
    nbinterrupts_cp :coverpoint nb_interrupts {
        bins zero = {0};
        bins greater_zero = {[1:$]};
        } endgroup: nbinterrupts_cg
