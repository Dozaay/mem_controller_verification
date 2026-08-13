class controller;
// inputs:
// req, done
  rand logic [2:0] req, done;
  logic [2:0] prev_req;

// outputs:
// mstate, accmodule, nb_interrupts
  constraint c_pulse {
    foreach (req[i]){
      prev_req[i] -> req[i] == 0;
    }
  } 

  constraint c_controller {
    // req and done cant be called at the same 
    (req & done) == '0;
    // only one done at a time 
    $countones(done) <= 1;
                          
  }

  constraint req_distribution {
    req dist {
      3'b000 := 10,
      3'b001 := 20,
      3'b010 := 20,
      3'b011 := 20,
      3'b100 := 20,
      3'b110 := 40,
      3'b101 := 20,
      3'b111 := 20
        
    };
}
  constraint done_distribution {
    done dist {
        3'b000 := 75,
        3'b001 := 30,
        3'b010 := 30,
        3'b100 := 30
    };
    $countones(done) <= 1;
}
 


endclass
