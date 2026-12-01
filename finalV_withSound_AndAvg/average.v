module average(CLOCK_50, x1, x2, x3, avgresult);
    input        CLOCK_50;
    input [15:0] x1, x2, x3; // 4-digit BCD lap times from laptimes/timer
    output reg [18:0] avgresult; // [15:0] = {thousands, hundreds, tens, ones} in BCD

    reg [15:0] b1, b2, b3;
    reg [17:0] sum_bin;
    reg [15:0] avg_bin;
    reg [15:0] shift_bin;
    reg [15:0] bcd_out;
    reg [2:0]  zero_cnt;
    integer i;

    always @(*) begin
        b1 = (x1[15:12] * 16'd1000) +
             (x1[11:8]  * 16'd100)  +
             (x1[7:4]   * 16'd10)   +
             {12'b0, x1[3:0]};

        b2 = (x2[15:12] * 16'd1000) +
             (x2[11:8]  * 16'd100)  +
             (x2[7:4]   * 16'd10)   +
             {12'b0, x2[3:0]};

        b3 = (x3[15:12] * 16'd1000) +
             (x3[11:8]  * 16'd100)  +
             (x3[7:4]   * 16'd10)   +
             {12'b0, x3[3:0]};

        zero_cnt = {2'b0, (x1 == 16'd0)} +
                   {2'b0, (x2 == 16'd0)} +
                   {2'b0, (x3 == 16'd0)};

        sum_bin = {2'b0, b1} + {2'b0, b2} + {2'b0, b3};

        if (zero_cnt == 3'd3)
            avg_bin = 16'd0;
        else if (zero_cnt == 3'd2)
            avg_bin = sum_bin[15:0];
        else if (zero_cnt == 3'd1)
            avg_bin = sum_bin / 18'd2;
        else
            avg_bin = sum_bin / 18'd3;

        shift_bin = avg_bin;
        bcd_out   = 16'd0;
        for (i = 0; i < 16; i = i + 1) begin
            if (bcd_out[3:0]   >= 4'd5) bcd_out[3:0]   = bcd_out[3:0]   + 4'd3;
            if (bcd_out[7:4]   >= 4'd5) bcd_out[7:4]   = bcd_out[7:4]   + 4'd3;
            if (bcd_out[11:8]  >= 4'd5) bcd_out[11:8]  = bcd_out[11:8]  + 4'd3;
            if (bcd_out[15:12] >= 4'd5) bcd_out[15:12] = bcd_out[15:12] + 4'd3;

            bcd_out   = {bcd_out[14:0], shift_bin[15]};
            shift_bin = {shift_bin[14:0], 1'b0};
        end

        avgresult = {3'b000, bcd_out};
    end
endmodule
