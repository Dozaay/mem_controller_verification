//============================================================
//	Module Name: mem_controller
//	Description: 
//
//	Author: David Velasco Perez
//	Date: 4/2/2026
//============================================================
module mem_controller(
  input clk,
  input reset,
  input [2:0] req,
  input [2:0] done,
  output logic [5:0] mstate, // 1-hot encoded
  output logic [1:0] accmodule, // current memory module
  output integer nb_interrupts  // nb of interruptions
);

	logic [5:0] ns, ps;
	
	  // Tiebreak 
	  // 0 - M2 turn to get memory
	  // 1 - M3 turn to get memory
	logic Tiebreak;
	  
	  // parameters to index done and req arrays
	localparam M1 = 0;
	localparam M2 = 1;
	localparam M3 = 2;
	// parameters to determine module accessing memory 
	localparam ACC_M1 = 2'b01;
	localparam ACC_M2 = 2'b10;
	localparam ACC_M3 = 2'b11;
    // current big issue is accmodule not retaining 
    // ... current module long enough 
    logic [1:0] current_mod;

	  // one-hot encoded states
	enum logic [5:0]{
	    IDLE = 6'b000001,
	    M1_STATE = 6'b000010,
	    M1_INTC1 = 6'b000100, 
	    M1_INTC2 = 6'b001000, 
	    M2M3_C1 = 6'b010000,
	    M2M3_C2 = 6'b100000
	} index;
	
//======================== Sequential Logic =============================
	  // set ps to ns, reset, whatever other stuff..
	always_ff @(posedge clk or posedge reset) begin
	    	if (reset) begin
		        ps <= IDLE;
		end else begin
			ps <= ns;
	
		end
	end
// logic to deal with nb_interrupts	
	always_ff @(posedge clk or posedge reset) begin
		if (reset) begin
			nb_interrupts <= 0;
		end else if ((ps == M2M3_C1 || ps == M2M3_C2) && (ns == M1_INTC1)) begin 
			nb_interrupts <= nb_interrupts+1;
		end
	
	end
	  
// Tie break logic	
	always_ff @(posedge clk or posedge reset) begin
		if (reset) begin
			Tiebreak <= 1'b0;
		end else if (req[M2] && req[M3] && ns == M2M3_C1) begin
			Tiebreak <= ~Tiebreak;
		end
	end
// fix for accmodule since implementing it in comb made a lot of issues
    always_ff @(posedge clk or posedge reset) begin
        // reset set accmodule to nothing
        if (reset) begin
            current_mod <= 2'b00;
        end else begin
            // M1 is taking mem 
            if (ns == M1_STATE || ns == M1_INTC1) begin
                current_mod <= ACC_M1;

            // M2 or M3 is taking mem
            end else if (ns == M2M3_C1 && ps != M2M3_C1) begin
                //Tie
                if (req[M2] && req[M3]) begin
                    // accmodule = M2 if tiebreak == 0, else M3
                    current_mod <= (Tiebreak == 1'b0) ? ACC_M2 : ACC_M3;
                end else if (req[M2]) begin
                    // if only M2 asserts req --> accmodule = M2
                    current_mod <= ACC_M2;
                end else begin
                    // else accmodule = M3
                    current_mod <= ACC_M3;

                end
                // nothing req then accmodule = 0
            end else if (ns == IDLE) begin
                current_mod <= 2'b00;
            end
        end
    end
	
	
//======================= Combinational Logic ============================
	  // Next state and output logic
	always_comb begin
	   	// Set outputs to initial values
		ns = ps;
		mstate = ps;
		accmodule = current_mod ;
	
	    case (ps)  
		// Checks req flag and determines next state based on priority, 
		// if none of the conditions are met then state stays in idle
//========================== IDLE STATE ==================================
	IDLE: begin
		if (req[M1]) begin 
		// if M1 flag asserts req flag while next state is M1_STATE
 			ns = M1_STATE;
		end else if(req[M2] || req[M3]) begin
            // if M2 or M3 assert req then go M2/M3 cycle 1 state
			ns = M2M3_C1;
		end
	end

//========================== M1 STATES ==================================
	// M1_STATE is accessing memory 
	// access memory indef
	M1_STATE: begin
		if(done[M1]) begin	
			// since done[M1] and req[M1] cant be asserted at the
			// same time, ns should never go back to M1_STATE

			// check if req flag is asserted by M2 or M3
            // same logic as IDLE
			if(req[M2] || req[M3]) begin
				ns = M2M3_C1;
			end else begin
                // if nothing reqs then back to IDLE
				ns = IDLE;
			end
		end		
        end
	// M1 is accessing memory but interrupted M2/M3
	M1_INTC1: begin
		// checks if done flag is asserted
		if(done[M1]) begin	
            // rinse and repeat logic
			if(req[M2] || req[M3]) begin
				ns = M2M3_C1;
			end else begin
				ns = IDLE;
			end
		// if done is not asserted then go to cycle 2
		end else begin 
			ns = M1_INTC2;
		end
	end
	M1_INTC2: begin
		// same logic is applied here from previous states, but since
		// we cap at 2 cycles we dont care if done flag is asserted
		if(req[M2] || req[M3]) begin
			ns = M2M3_C1;
		end else begin
			ns = IDLE;
		end
	end
//========================== M2M3 STATES ==================================
	M2M3_C1: begin
        
		if (done[M2] || done[M3]) begin 
			if (req[M1]) begin
                // go to normal M1 state when M2/M3 a have finished
				ns = M1_STATE;
			// prevent done and req assertions of same module
            // from messng with intended functionality when 
            // done at same time
			end else if((!done[M2] && req[M2]) || (!done[M3] && req[M3])) begin
                // rinse and repeat logic
				ns = M2M3_C1;
			end else begin 
				ns = IDLE;
			end

        // check if M1 interrupts M2M3
        // if so then then got M1_interrupt state
        // interrupt counter increments is seq log
		end else if (req[M1]) begin
			ns = M1_INTC1;
		end else begin 
            // if not done and M1 not asserting req flag
            // go to second cylce
			ns = M2M3_C2;
		end
        end
	M2M3_C2: begin 
	// should be the same type of logic as IDLE
		if (req[M1]) begin 
		// if M1 flag asserts req flag while next state is M1_STATE
 			ns = M1_INTC1;
            // prevent same module from asserting done/req flag at smae time
		end else if((!done[M2] && req[M2]) || (!done[M3] && req[M3])) begin
            //rinse and repeat
			ns = M2M3_C1;
		end else begin 
			ns = IDLE;
		end

	end
    // default IDLE state
	default: ns = IDLE;
endcase
end
endmodule
