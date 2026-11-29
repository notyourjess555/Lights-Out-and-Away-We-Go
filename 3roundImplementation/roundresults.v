// roundresults.v 
//
// ROLE: remember the result of each of the 3 rounds for both players, VGA can colour the circles.
//
// 2'b00 = grey  (not played yet, or lost the round)
// 2'b01 = green (won the round; in 1 player mode: finished without false start)
// 2'b10 = red   (false start)
//
// p1_res[1:0] = round 1, p1_res[3:2] = round 2, p1_res[5:4] = round 3 (same for p2)
// each two bit represent what to display on circle

module roundresults(CLOCK_50, resetn, state, round, multip, p1_false_start, p2_false_start, p1_finished, p2_finished, winner, p1_res, p2_res);

    input CLOCK_50;
    input resetn;
    input [2:0] state;
    input [1:0] round;            
    input winner;
    input multip; //0 = 1 player, 1 = 2 players
    input p1_false_start, p2_false_start;
    input p1_finished, p2_finished; 

    output reg [5:0] p1_res, p2_res;

    parameter IDLE = 3'd0, RESULT = 3'd4;

    reg[1:0] p1_now, p2_now;

    always@(*)
    begin
        //start with grey always, default
        p1_now = 2'b00;
        p2_now = 2'b00;

        if(p1_false_start)
        begin
            p1_now <= 2'b10;
            if(multip)
                p2_now <= 2'b01;
        end

        else if(p2_false_start)
        begin
            p2_now <= 2'b10;
            p1_now <= 2'b01; //p1 wins
        end

        else if(!multip)
        begin
            if(p1_finished)
                p1_now = 2'b01;
        end

        else if (p1_finished || p2_finished)
        begin
            if(winner)
                p2_now = 2'b01; //p2 wins
            else
                p1_now = 2'b01; //p1 wins
        end
    end

    //keep traxk of rounds
    always@(posedge CLOCK_50)
    begin
        if(!resetn || state == IDLE)
        begin
            p1_res <= 6'b0;
            p2_res <= 6'b0;
        end
        else if(state == RESULT)
        begin   
            case(round)
                2'd1: 
                begin
                    p1_res[1:0] <= p1_now;
                    p2_res[1:0] <= p2_now;
                end
                2'd2: 
                begin
                    p1_res[3:2] <= p1_now;
                    p2_res[3:2] <= p2_now;
                end
                2'd3: 
                begin
                    p1_res[5:4] <= p1_now;
                    p2_res[5:4] <= p2_now;
                end
                default: ;
            endcase
        end
    end

endmodule
