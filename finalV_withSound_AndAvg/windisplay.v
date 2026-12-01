// windisplay.v - which player's result is shown on the HEX displays
//
// ROLE: 1.AUTO display when RESULT starts: the round WINNER
//       2.switch to MANUAL after SW[3] is flipped during RESULT: SW[3] down = P1, up = P2
//
//   SW[2] down = this round's time (0000 after a false start: nobody played)
//   SW[2] up   = best time
module windisplay(CLOCK_50, resetn, state, winner, SW3, p1_time, p2_time, p1_best, p2_best, hex_time, hex_best, HEX, p1avg, p2avg, avgTime);

    input CLOCK_50;
    input resetn;
	 input [15:0] p1avg, p2avg;
    input [2:0] state;
    input winner; //0 = P1, 1 = P2
    input SW3; //SW[3]
    input [15:0] p1_time, p2_time; //this round
    input [15:0] p1_best, p2_best; //best

    output [15:0] hex_time, hex_best; //1 = show best time
    output [6:0] HEX; 
	 output [15:0] avgTime;

    parameter RESULT = 3'd4;

    reg sw_at_result;         //SW[3] position when RESULT started
    reg manual;               //1 = SW[3] was flipped during this RESULT

    always@(posedge CLOCK_50)
    begin
      if(!resetn || state != RESULT) //keep track for sw input
        begin
            manual <= 1'b0;
            sw_at_result <= SW3; //keep updating until RESULT starts
        end
        else if(SW3 != sw_at_result) //meaning that 
            manual <= 1'b1;                          //SW[3] moved -> manual
    end

    wire show_player; //for manual controller
    assign show_player = manual ? SW3 : winner; //1 then maunal, or else not in result deisplay winner first
	 
    //show time 
    assign hex_time = show_player ? p2_time : p1_time;
    assign hex_best = show_player ? p2_best : p1_best;
	 assign avgTime = show_player ? p2avg : p1avg;

    assign HEX = (state != RESULT && state != 3'd5) ? 7'b1111111 :
                 (show_player ? 7'b0100100 : 7'b1111001);  

endmodule