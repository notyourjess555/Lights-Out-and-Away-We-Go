// top.v  -  connects all modules to test
//
// KEYS:
// KEY[0] - reset (reset everything)
// KEY[1] - player 1 reaction button
// KEY[2] - start round / back to start screen
// KEY[3] - player 2 reaction button
//
// LEDs:
// LEDR[4:0] - the 5 traffic lights
// LEDR[7:5] - current state (0 IDLE, 1 LIGHTS, 2 HOLD, 3 GO, 4 RESULT)
// LEDR[8]   - player 1 reacted
// LEDR[9]   - player 1 false start
//
// HEX:
// HEX3 HEX2 HEX1 HEX0 = thousands hundreds tens ones 
// 
// SW:
// SW[0] - mode: down = 1 player, up = 2 players
// SW[2] - down = this round's time, up = best time
// SW[3] - down = player 1, up = player 2

module top(SW, CLOCK_50, KEY, LEDR, HEX0, HEX1, HEX2, HEX3, HEX5, VGA_R, VGA_G, VGA_B, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK, AUD_ADCDAT, AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK, FPGA_I2C_SDAT, AUD_XCK, AUD_DACDAT, FPGA_I2C_SCLK);

    input CLOCK_50;
    input [3:0] KEY;
    output [9:0] LEDR;
    output [6:0] HEX0, HEX1, HEX2, HEX3, HEX5;
	 input [9:0] SW;
	 
    //outputs (to the VGA pins)
    output [7:0] VGA_R;
    output [7:0] VGA_G;
    output [7:0] VGA_B;
    output VGA_HS;
    output VGA_VS;
    output VGA_BLANK_N;
    output VGA_SYNC_N;
    output VGA_CLK;

    input         AUD_ADCDAT;
    inout         AUD_BCLK;
    inout         AUD_ADCLRCK;
    inout         AUD_DACLRCK;
    inout         FPGA_I2C_SDAT;
    output        AUD_XCK;
    output        AUD_DACDAT;
    output        FPGA_I2C_SCLK;

    //------------code------------//

    parameter GO = 3'd3, LIGHTS = 3'd1, IDLE = 3'd0;

    wire resetn;
    wire one_millisecond;
    wire start_pulse, p1_pulse, p2_pulse;
    wire [2:0] state;
    wire [4:0] lights;
    wire p1_false_start;
    wire [15:0] p1_reaction_ms;   //4 BCD digits
    wire [15:0] p2_reaction_ms; 
    wire p1_finished;
    wire [3:0] random_value;
    wire multip;
    wire p2_false_start;
    wire p2_finished;
    wire winner;
    wire lightTrigger;
    //(new)
    wire [3:0] num;
    wire [1:0] round;
    wire [5:0] p1_res, p2_res; //colour results per round

	
	//reset button
    assign resetn = KEY[0];
	 
	 //game dafaults 

    gameclock U1(CLOCK_50, resetn, one_millisecond);

    userinput U2(CLOCK_50, resetn, KEY, start_pulse, p1_pulse, p2_pulse);

    gamecontroller U3(CLOCK_50, resetn, one_millisecond, start_pulse, p1_pulse, p1_finished, num,
                      state, lights, p1_false_start, multip, p2_pulse, p2_finished, p2_false_start, winner, lightTrigger, round,
						p1_reaction_ms, p2_reaction_ms);


	wire finished;
	assign finished = (p1_finished || p2_finished);

    //timer clears in IDLE, counts in GO
    timer T1(CLOCK_50, resetn, one_millisecond, (state == IDLE) || (state == LIGHTS), (state == GO),
                   p1_pulse, p1_reaction_ms, p1_finished);
    timer T2(CLOCK_50, resetn, one_millisecond, (state == IDLE) || (state == LIGHTS), (state == GO) && multip,
                   p2_pulse, p2_reaction_ms, p2_finished);
						 

	//vga			 
	vgadisplaycircle U5 (CLOCK_50, resetn, lights, state, round, p1_res, p2_res, VGA_R, VGA_G, VGA_B, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK);
	roundresults RR(CLOCK_50, resetn, state, round, multip, p1_false_start, p2_false_start, p1_finished, p2_finished, winner, p1_res, p2_res);
	
	//muti mode choice
    p1p2 U6(KEY[2], SW[0], multip, CLOCK_50);
	
	//audio output
    audio U8(CLOCK_50, KEY[3:0], AUD_ADCDAT, AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK, FPGA_I2C_SDAT, AUD_XCK, AUD_DACDAT, FPGA_I2C_SCLK, SW[3:0], lightTrigger, winP1, winP2);

    //random value
    assign random_value = 4'd4;
	ranNum U9(CLOCK_50, KEY[2], num);
    
	wire [3:0] bestDig1;
	wire [3:0] bestDig2;
	wire [3:0] bestDig3;
	wire [3:0] bestDig4;
	
	 //default: timeout would save 5000 ms as best
    wire [15:0] p1_valid_ms, p2_valid_ms;
    assign p1_valid_ms = p1_finished ? p1_reaction_ms : 16'h0000;
    assign p2_valid_ms = p2_finished ? p2_reaction_ms : 16'h0000;


    //SW[3] picks which player's numbers go to the HEX

    //best scores
	wire [15:0] p1_best_reaction_ms;
    wire [15:0] p2_best_reaction_ms;
	 
	bestscore U7(p1_valid_ms, p1_best_reaction_ms, CLOCK_50, resetn, state);
   bestscore U10(p2_valid_ms, p2_best_reaction_ms, CLOCK_50, resetn, state);

	
	 wire [18:0] avgTimep1, avgTimep2;
    wire [15:0] r1p1, r2p1, r3p1, r1p2, r2p2, r3p2;

    laptimes U11(CLOCK_50, resetn, state, round, p1_reaction_ms, r1p1, r2p1, r3p1, p1_false_start);
    laptimes U12(CLOCK_50, resetn, state, round, p2_reaction_ms, r1p2, r2p2, r3p2, p2_false_start);


    average U13(CLOCK_50, r1p1, r2p1, r3p1, avgTimep1);
    average U14(CLOCK_50, r1p2, r2p2, r3p2, avgTimep2);
	 
	 wire winP1, winP2;
	 
	 winnerRounds U15(CLOCK_50, winP1, winP2, avgTimep1, avgTimep2, ~resetn, state, multip);
	
	wire [15:0] avgp1, avgp2;
	assign avgp1 = avgTimep1[15:0];
	assign avgp2 = avgTimep2[15:0];
	
	wire [15:0] hex_time, hex_best;
	wire [15:0] avgDigit;
	windisplay H5(CLOCK_50, resetn, state, winner, SW[3], p1_reaction_ms, p2_reaction_ms, p1_best_reaction_ms, p2_best_reaction_ms, hex_time, hex_best, HEX5, avgp1, avgp2, avgDigit); //winner display

    //reaction time on the HEX displays (NEW: SW[2] picks this round / best)
    hexdisplay H0(hex_time[3:0],   hex_best[3:0], 		avgDigit[3:0],   HEX0, SW[4:2], state);   //ones
    hexdisplay H1(hex_time[7:4],   hex_best[7:4], 		avgDigit[7:4],   HEX1, SW[4:2], state);   //tens
    hexdisplay H2(hex_time[11:8],  hex_best[11:8],		avgDigit[11:8],  HEX2, SW[4:2], state);   //hundreds
    hexdisplay H3(hex_time[15:12], hex_best[15:12],	avgDigit[15:12], HEX3, SW[4:2], state);   //thousands
	 
    assign LEDR[4:0] = lights;
    assign LEDR[7:5] = state;
    assign LEDR[8]   = p1_finished;
    assign LEDR[9]   = winner;

endmodule