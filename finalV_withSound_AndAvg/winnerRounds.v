module winnerRounds(CLOCK_50, winP1Trigger, winP2Trigger, p1Avg, p2Avg, reset, state, p1orp2);
    input CLOCK_50;
    input reset;
    input p1orp2;
    input [2:0] state;
    input [18:0] p1Avg;
    input [18:0] p2Avg;
    wire p1Win, p2Win;
    assign p1Win = ((p1Avg < p2Avg) && (state == 3'd5) && (p1orp2));
    assign p2Win = (p1Avg > p2Avg && (state == 3'd5) && (p1orp2));

    reg p1_win_state_d;
    reg p2_win_state_d;

    output winP1Trigger, winP2Trigger;
    assign winP1Trigger = p1Win && !p1_win_state_d;
    assign winP2Trigger = p2Win && !p2_win_state_d;

    always @(posedge CLOCK_50) 
    begin
        if (reset || (state != 3'd5) || (p1orp2 == 0))
            p1_win_state_d <= 1'b0;
        else
            p1_win_state_d <= p1Win;
    end

    always @(posedge CLOCK_50) 
    begin
        if (reset || (state != 3'd5) || (p1orp2 == 0))
            p2_win_state_d <= 1'b0;
        else
            p2_win_state_d <= p2Win;
    end
endmodule

