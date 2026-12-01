module audio (
	// Inputs
	CLOCK_50,
	KEY,

	AUD_ADCDAT,

	// Bidirectionals
	AUD_BCLK,
	AUD_ADCLRCK,
	AUD_DACLRCK,

	FPGA_I2C_SDAT,

	// Outputs
	AUD_XCK,
	AUD_DACDAT,

	FPGA_I2C_SCLK,
	SW,

	lightTrigger,
	winP1Trigger,
	winP2Trigger
);

/*****************************************************************************
 *                           Parameter Declarations                          *
 *****************************************************************************/
// Adjust to the last word index in each .mif file (or 16'hFFFF if full)
localparam [15:0] P1_WIN_END_ADDR = 16'H7FFF;
localparam [15:0] P2_WIN_END_ADDR = 16'H7FFF;

/*****************************************************************************
 *                             Port Declarations                             *
 *****************************************************************************/
input				CLOCK_50;
input		[3:0]	KEY;
input		[3:0]	SW;

input				AUD_ADCDAT;

inout				AUD_BCLK;
inout				AUD_ADCLRCK;
inout				AUD_DACLRCK;

inout				FPGA_I2C_SDAT;

input				lightTrigger;
input				winP1Trigger;
input				winP2Trigger;

output				AUD_XCK;
output				AUD_DACDAT;

output				FPGA_I2C_SCLK;

/*****************************************************************************
 *                 Internal Wires and Registers Declarations                 *
 *****************************************************************************/
wire				audio_in_available;
reg		[31:0]		left_channel_audio_in;
reg		[31:0]		right_channel_audio_in;
wire				read_audio_in;

wire				audio_out_allowed;
wire	[31:0]		left_channel_audio_out;
wire	[31:0]		right_channel_audio_out;
reg					write_audio_out;

wire	[31:0]		q_data;
wire	[31:0]		q_p1;
wire	[31:0]		q_p2;

wire				reset;
wire				any_playing;

// lightTrigger sound state
reg					playback;
reg		[15:0]		addr_cnt;
reg					delay;
reg					enable;

// Player 1 win sound (Sound A) state
reg					p1_playback;
reg		[15:0]		p1_addr;
reg		[2:0]			p1_div_cnt;
reg					p1_delay;
reg					p1_enable;

// Player 2 win sound (Sound B) state
reg					p2_playback;
reg		[15:0]		p2_addr;
reg		[2:0]			p2_div_cnt;
reg					p2_delay;
reg					p2_enable;

/*****************************************************************************
 *                             Sequential Logic                              *
 *****************************************************************************/
assign reset       = ~KEY[0];
assign any_playing = playback || p1_playback || p2_playback;

// lightTrigger sound state
always @(posedge CLOCK_50) begin
	if (reset) begin
		addr_cnt <= 16'd0;
		playback <= 1'b0;
	end else if (lightTrigger) begin
		addr_cnt <= 16'd0;
		playback <= 1'b1;
	end else if (audio_out_allowed && playback && enable) begin
		if (addr_cnt == 16'h2A5D) begin
			addr_cnt <= 16'd0;
			playback <= 1'b0;
		end else begin
			addr_cnt <= addr_cnt + 16'd1;
		end
	end
end

// Player 1 and Player 2 win sound states (single driver per register)
always @(posedge CLOCK_50) begin
	if (reset) begin
		p1_addr     <= 16'd0;
		p1_playback <= 1'b0;
		p2_addr     <= 16'd0;
		p2_playback <= 1'b0;
	end else begin
		if (winP1Trigger) begin
			p1_addr     <= 16'd0;
			p1_playback <= 1'b1;
			p2_playback <= 1'b0;
		end else if (audio_out_allowed && p1_playback && p1_enable) begin
			if (p1_addr == P1_WIN_END_ADDR) begin
				p1_addr     <= 16'd0;
				p1_playback <= 1'b0;
			end else begin
				p1_addr     <= p1_addr + 16'd1;
			end
		end

		if (winP2Trigger) begin
			p2_addr     <= 16'd0;
			p2_playback <= 1'b1;
			p1_playback <= 1'b0;
		end else if (audio_out_allowed && p2_playback && p2_enable) begin
			if (p2_addr == P2_WIN_END_ADDR) begin
				p2_addr     <= 16'd0;
				p2_playback <= 1'b0;
			end else begin
				p2_addr     <= p2_addr + 16'd1;
			end
		end
	end
end

// 24 kHz divider for lightTrigger sound
always @(posedge CLOCK_50) begin
	if (reset) begin
		enable <= 1'b0;
		delay  <= 1'b0;
	end else if (audio_out_allowed && playback) begin
	if (delay) begin
		enable <= 1'b1;
	end else begin
		enable <= 1'b0;
	end
		delay <= ~delay;
	end
end


always @(posedge CLOCK_50) begin
	if (reset) begin
		p1_enable <= 1'b0;
		p1_div_cnt  <= 3'b0;
	end else if (audio_out_allowed && p1_playback) begin
	if (p1_div_cnt == 3'd2) begin
		p1_enable <= 1'b1;
	end else begin
		p1_enable <= 1'b0;
	end
		if (p1_div_cnt == 3'd2)
			p1_div_cnt <= 3'd0;
		else
			p1_div_cnt <= p1_div_cnt + 1'b1;
	end
end

always @(posedge CLOCK_50) begin
	if (reset) begin
		p2_enable <= 1'b0;
		p2_div_cnt  <= 3'b0;
	end else if (audio_out_allowed && p2_playback) begin
	if (p2_div_cnt == 3'd2) begin
		p2_enable <= 1'b1;
	end else begin
		p2_enable <= 1'b0;
	end
		if (p2_div_cnt == 3'd2)
			p2_div_cnt <= 3'd0;
		else
			p2_div_cnt <= p2_div_cnt + 1'b1;
	end
end


// 24 kHz divider for Player 1 win sound
/*
always @(posedge CLOCK_50) begin
	if (reset) begin
		p1_enable  <= 1'b0;
		p1_div_cnt <= 3'd0;
	end else if (audio_out_allowed && p1_playback) begin
		if (p1_div_cnt == 3'd5) begin
			p1_div_cnt <= 3'd0;
			p1_enable  <= 1'b1;
		end else begin
			p1_div_cnt <= p1_div_cnt + 3'd1;
			p1_enable  <= 1'b0;
		end
	end else begin
		p1_div_cnt <= 3'd0;
		p1_enable  <= 1'b0;
	end
end




// 24 kHz divider for Player 2 win sound

always @(posedge CLOCK_50) begin
	if (reset) begin
		p2_enable  <= 1'b0;
		p2_div_cnt <= 3'd0;
	end else if (audio_out_allowed && p2_playback) begin
		if (p2_div_cnt == 3'd5) begin
			p2_div_cnt <= 3'd0;
			p2_enable  <= 1'b1;
		end else begin
			p2_div_cnt <= p2_div_cnt + 3'd1;
			p2_enable  <= 1'b0;
		end
	end else begin
		p2_div_cnt <= 3'd0;
		p2_enable  <= 1'b0;
	end
end
*/
// Write audio sample to DAC when allowed and any sound is active
always @(posedge CLOCK_50) begin
	if (reset) begin
		write_audio_out <= 1'b0;
	end else if (audio_out_allowed) begin
		write_audio_out <= any_playing;
	end
end

/*****************************************************************************
 *                         Combinational Logic                             *
 *****************************************************************************/
assign left_channel_audio_out =
	playback    ? {q_data[31:16], 16'b0} :
	p1_playback ? {q_p1[31:16],   16'b0} :
	p2_playback ? {q_p2[31:16],   16'b0} :
	32'd0;

assign right_channel_audio_out =
	playback    ? {q_data[15:0], 16'b0} :
	p1_playback ? {q_p1[15:0],  16'b0} :
	p2_playback ? {q_p2[15:0],  16'b0} :
	32'd0;

/*****************************************************************************
 *                              Internal Modules                             *
 *****************************************************************************/
intel_sound intel_sound_inst (
	.address ( addr_cnt ),
	.clock   ( CLOCK_50 ),
	.data    (          ),
	.wren    ( 1'b0     ),
	.q       ( q_data   )
);

win_p1_sound win_p1_sound_inst (
	.address ( p1_addr  ),
	.clock   ( CLOCK_50 ),
	.data    (          ),
	.wren    ( 1'b0     ),
	.q       ( q_p1     )
);

win_p2_sound win_p2_sound_inst (
	.address ( p2_addr  ),
	.clock   ( CLOCK_50 ),
	.data    (          ),
	.wren    ( 1'b0     ),
	.q       ( q_p2     )
);

Audio_Controller Audio_Controller (
	// Inputs
	.CLOCK_50                  (CLOCK_50),
	.reset                     (~KEY[0]),

	.clear_audio_in_memory     (),
	.read_audio_in             (read_audio_in),

	.clear_audio_out_memory    (),
	.left_channel_audio_out    (left_channel_audio_out),
	.right_channel_audio_out   (right_channel_audio_out),
	.write_audio_out           (write_audio_out),

	.AUD_ADCDAT                (AUD_ADCDAT),

	// Bidirectionals
	.AUD_BCLK                  (AUD_BCLK),
	.AUD_ADCLRCK               (AUD_ADCLRCK),
	.AUD_DACLRCK               (AUD_DACLRCK),

	// Outputs
	.audio_in_available        (audio_in_available),
	.left_channel_audio_in     (),
	.right_channel_audio_in    (),

	.audio_out_allowed         (audio_out_allowed),

	.AUD_XCK                   (AUD_XCK),
	.AUD_DACDAT                (AUD_DACDAT)
);

avconf #(.USE_MIC_INPUT(1)) avc (
	.FPGA_I2C_SCLK             (FPGA_I2C_SCLK),
	.FPGA_I2C_SDAT             (FPGA_I2C_SDAT),
	.CLOCK_50                  (CLOCK_50),
	.reset                     (~KEY[0])
);

endmodule