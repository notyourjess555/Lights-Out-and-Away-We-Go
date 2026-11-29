//-------------------------------------------------------------
//laptimes.v 
//
//ROLE: to remember one player's reaction time for 3 rounds
//TWO PLAYER: call this function twice
//-------------------------------------------------------------
module laptimes(CLOCK_50, resetn, state, round, reaction_ms, lap1, lap2, lap3);

    input CLOCK_50;
    input resetn;
    input [2:0] state;
    input [2:0] round;
    input [15:0] reaction_ms; //from timer.v

    output reg [15:0] lap1, lap2, lap3;

    parameter IDLE = 3'd0, RESULT = 3'd4;

    always@ (posedge CLOCK_50)
    begin
        if(resetn = 1'b0|| state == IDLE)
        begin
            lap1 <= 16'h0000;
            lap2 <= 16'h0000;
            lap3 <= 16'h0000;
        end
        else if(state == RESULT)
        begin
            case(round)
                2'd1:
                    lap1 <= reaction_ms;
                2'd2:
                    lap2 <= reaction_ms;
                2'd3:
                    lap3 <= reaction_ms;
            endcase
        end
    end
endmodule
