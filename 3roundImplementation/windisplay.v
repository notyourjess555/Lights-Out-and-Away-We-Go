// windisplay.v - which player's result is shown on the HEX displays
//
// ROLE: 1.AUTO display when RESULT starts: the round WINNER
//       2.switch to MANUAL after SW[3] is flipped during RESULT: SW[3] down = P1, up = P2
//
//   SW[2] down = this round's time (0000 after a false start: nobody played)
//   SW[2] up   = best time
module windisplay(CLOCK_50, resetn, state, winner, SW_player, SW_best, show_p2, show_best, HEX);

    input CLOCK_50;
    input resetn;
    input [2:0] state;
    input winner; //0 = P1, 1 = P2
    input SW_player; //SW[3]
    input SW_best; //SW[2]

    output show_player; //1 = show player
    output show_best; //1 = show best time
    output [6:0] HEX; 

    parameter RESULT = 3'd4;

    reg sw_at_result;         //SW[3] position when RESULT started
    reg manual;               //1 = SW[3] was flipped during this RESULT

    always@(posedge CLOCK_50)
    begin
      if(!resetn || state != RESULT) //keep track for sw input
        begin
            manual <= 1'b0;
            sw_at_result <= SW_player; //keep updating until RESULT starts
        end
      else if(SW_player != sw_at_result) //meaning that 
            manual <= 1'b1;                          //SW[3] moved -> manual
    end

    assign show_player = manual ? SW_player : winner; //1 then maunal, or else not in result deisplay winner first
    assign show_best = SW_best; //SW[2] always picks round time / best

    assign HEX = (state != RESULT) ? 7'b1111111 :
                 (show_p2 ? 7'b0100100 : 7'b1111001);  

endmodule
