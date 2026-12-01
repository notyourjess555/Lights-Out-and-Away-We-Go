module bestscore(reaction, bestReact, CLOCK_50, resetn, done);
    input [15:0] reaction;
    output [15:0] bestReact;
    input [2:0] done;
    reg [15:0] currReact;
	 input CLOCK_50;
	 input resetn;
    assign bestReact = currReact;
    always@(posedge CLOCK_50)
    begin
        if (!resetn)
            currReact <= 16'h0000;
        if ((done == 3'd4) && reaction > 16'd0 && (currReact == 16'd0 || reaction < currReact))
            currReact <= reaction;
    end
endmodule