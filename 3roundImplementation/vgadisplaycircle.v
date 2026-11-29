// vgadisplaycircle.v (three final round version)
//
// ROLE: draw the 5 traffic lights on the monitor using an FSM + counters.
//
// GAME LOOP (screen):
//   1. INIT   : CLEAR paints the whole 640x480 screen black, then draws all 5 lights grey
//   2. WAIT   : do nothing until "lights" is different from what is on screen
//   3. DRAW   : go through the 5 lights, only redraw the ones that changed
//               (draw = red box, erase = grey box), then go back to WAIT
//
// COUNTERS:
//   XC - x inside the box (or inside the screen while clearing)
//   YC - y inside the box (or inside the screen while clearing)
//   LC - which light we are checking (0 = leftmost ... 4 = rightmost)
//
// STATES:
// CLEAR      - one pixel per clock, XC 0..319 then YC + 1, until (319,239)
// WAIT       - hold all counters at 0, wait for lights to change
// CHECK      - did light LC change? yes -> DRAW_ROW, no -> NEXT_LIGHT
// DRAW_ROW   - draw one pixel of light LC per clock, XC + 1
// NEXT_ROW   - XC back to 0, YC + 1 (same as state C in boxmaking.v)
// NEXT_LIGHT - remember what light LC now shows, LC + 1

module vgadisplaycircle(CLOCK_50, resetn, lights, state, round, p1_res, p2_res, VGA_R, VGA_G, VGA_B, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK);

    //-------variables-------//

    //input
	input CLOCK_50;
    input resetn;
    input [4:0] lights;
    input [2:0] state;   
    input [1:0] round;
    input [5:0] p1_res, p2_res; results colour code


    //outputs (VGA pins)
    output [7:0] VGA_R;
    output [7:0] VGA_G;
    output [7:0] VGA_B;
    output VGA_HS;
    output VGA_VS;
    output VGA_BLANK_N;
    output VGA_SYNC_N;
    output VGA_CLK;

    //--------------STATES-----------//
    parameter CLEAR = 3'd0, WAIT = 3'd1, CHECK = 3'd2, DRAW_ROW = 3'd3,
    NEXT_ROW = 3'd4, NEXT_LIGHT = 3'd5

    //----STATES FOR RESULT TOP BAR---//
    ITEM_START = 4'd6, DRAW_ITEM = 4'd7, NEXT_IROW = 4'd8, NEXT_ITEM = 4'd9;

    //---RESULTS BAR---//
    parameter LAST_ITEM = 3'd6;
    
    //---RESULT COLOUR---//
    parameter BAR = 9'b001_001_001; //top bar colour
    parameter TEXT = 9'b110_110_110; //text colour
    parameter C_GREY  = 9'b101_101_101; //lost
    parameter C_GREEN = 9'b001_110_001; //won
    parameter C_RED   = 9'b111_000_000; //false start


    //-------------screen-------------//
    parameter X_START = 97;   //x of the leftmost light (top-left corner)
    parameter Y_START = 85;   //y of all lights (top-left corner)
    parameter BOX_W = 14;      //each light box is BOX_W x BOX_H pixels
    parameter BOX_H = 28;      //2 bulbs stacked vertically
    parameter SPACING = 28;    //distance between the left edges of two lights

    parameter BLACK = 9'b000_000_000;  //colour = RRR GGG BBB
    parameter RED   = 9'b111_000_000;
    parameter GREY  = 9'b010_010_010;

    //------light bulb glow--------//
    parameter DARK_RED  = 9'b100_000_000;
    parameter DARK_GREY = 9'b001_001_001;

    //-------------round light-------------//
    parameter CENTER_X = 7;    //bulb centre x inside the box
    parameter CENTER_Y1 = 7;   //top bulb centre y inside the box
    parameter CENTER_Y2 = 20;  //bottom bulb centre y inside the box
    parameter INNER_R2 = 20;   //bulb radius ~4.5 -> 4.5*4.5
    parameter OUTER_R2 = 42;   //glow ring radius ~6.5 -> 6.5*6.5
	
    //------counters----//
    wire [8:0] XC; //X-coordinate
    wire [7:0] YC; //Y-coordinate
    wire [2:0] LC; //Light counter

    //-------------screen right now----------------//
    reg [4:0] drawn_lights;
    reg target_on; //1 red, 0 
    //new for banner
    reg banner_erased; //1=press start(default)

    //light LC in the game right now
    wire light_now;

    //light LC on the screen right now
    wire light_drawn;

    assign light_now = lights[3'd4 - LC];
    assign light_drawn = drawn_lights[3'd4 - LC];

    //----FSM signals----//
    reg[2:0] y_Q, Y_D;  //current state, next state
    reg write;
    reg [8:0] colour;
    reg Lxc, Lyc, Llc;  //load counter to 0
    reg Exc, Eyc, Elc;  //enable counter

    //-----round light-----//
    //colour depends on distance from the box centre

    wire signed [6:0] dx, dy;  //signed: negative = left of / above the centre
    wire [9:0] dist2;          //distance squared (no square root needed)
    //Changed
	//top half of the box -> measure from the top bulb
	//bottom half -> from the bottom bulb
    assign dx = $signed({2'b00, XC[4:0]}) - CENTER_X;
    assign dy = (YC < 14) ? ($signed({2'b00, YC[4:0]}) - CENTER_Y1)
                          : ($signed({2'b00, YC[4:0]}) - CENTER_Y2);
    assign dist2 = dx*dx + dy*dy;
	
	reg [8:0] light_colour;
    always@(*)
    begin
        if(dist2 < INNER_R2)        light_colour = target_on ? RED : GREY;            //bulb
        else if(dist2 < OUTER_R2)   light_colour = target_on ? DARK_RED : DARK_GREY;  //glow ring
        else                        light_colour = BLACK;                             //housing
    end

    //------------------------code------------------------//

    //-----counters-----//
    Up_count UX (9'd0, CLOCK_50, resetn, Lxc, Exc, XC);
        defparam UX.n = 9;
    Up_count UY (8'd0, CLOCK_50, resetn, Lyc, Eyc, YC);
        defparam UY.n = 8;
    Up_count UL (3'd0, CLOCK_50, resetn, Llc, Elc, LC);
        defparam UL.n = 3;

    //----bar circle tracking----//
    wire [2:0] IC;
    Up_count UI (3'd0, CLOCK_50, resetn, Lic, Eic, IC);
        defparam UI.n = 3;

    //----screen right now(top bar)-----//
    reg [1:0] s_round;
    reg [5:0] s_p1, s_p2;

    //---pixel location---//
    reg [8:0] item_x; 
    reg [7:0] item_y;
    reg is_digit;  //1 = round digit (5x9), 0 = circle (7x7)
    reg [1:0] res; //circle result code
    always@(*)
    begin
        item_x = 9'd0; item_y = 8'd0; is_digit = 1'b0; res = 2'b00;
        case(IC)
            //where to place(x, y), new round or not, colour for results
            3'd0: begin item_x = 9'd45;  item_y = 8'd10; is_digit = 1'b1; end   //ROUND x / 3
            3'd1: begin item_x = 9'd259; item_y = 8'd7;  res = s_p1[1:0]; end   //P1 round 1
            3'd2: begin item_x = 9'd281; item_y = 8'd7;  res = s_p1[3:2]; end   //P1 round 2
            3'd3: begin item_x = 9'd302; item_y = 8'd7;  res = s_p1[5:4]; end   //P1 round 3
            3'd4: begin item_x = 9'd259; item_y = 8'd16; res = s_p2[1:0]; end   //P2 round 1
            3'd5: begin item_x = 9'd281; item_y = 8'd16; res = s_p2[3:2]; end   //P2 round 2
            3'd6: begin item_x = 9'd302; item_y = 8'd16; res = s_p2[5:4]; end   //P2 round 3
            default: ;
        endcase
    end

    //---size of results 7 seg box--//
    wire [3:0] item_w, item_h;
    assign item_w = is_digit ? 4'd5 : 4'd7;
    assign item_h = is_digit ? 4'd9 : 4'd7;

    //---digitpixel----//
    //draw the number lines or not
    wire digit_on;
    digitpixel DP(s_round, XC[2:0], YC[3:0], digit_on);

    //----results circle---//

    //same idea as traffic light
    //circle of radius ~3, centre (3,3) of the 7x7 box

    wire signed [4:0] cdx, cdy;
    wire [5:0] cdist2;
    assign cdx = $signed({2'b00, XC[2:0]}) - 5'sd3;
    assign cdy = $signed({2'b00, YC[2:0]}) - 5'sd3;
    assign cdist2 = cdx*cdx + cdy*cdy;
    wire circle_on;
    assign circle_on = (cdist2 <= 6'd10);

    //choose colour
    reg [8:0] item_colour;
    always@(*)
    begin
        if(is_digit)
            item_colour = digit_on ? TEXT : BAR;
        else if(!circle_on)
            item_colour = BAR;   
        else if(res == 2'b01)
            item_colour = C_GREEN;
        else if(res == 2'b10)
            item_colour = C_RED;
        else
            item_colour = C_GREY;
    end
        defparam UL.n = 3;


    //-------FSM-------//
    always@(*)
    begin
        case(y_Q)

            CLEAR: if(YC < 239 || XC < 319) Y_D = CLEAR;
                else Y_D = WAIT;

			WAIT: if(bar_changed) Y_D = ITEM_START; //redraw round number
                else if(lights != drawn_lights) Y_D = CHECK;
                else Y_D = WAIT;

            ERASE_BANNER: if(YC < BANNER_H-1 || XC < 319) Y_D = ERASE_BANNER;
                    else Y_D = WAIT;

            CHECK: if(light_now != light_drawn) Y_D = DRAW_ROW;
                else Y_D = NEXT_LIGHT;

			DRAW_ROW:  if(XC != BOX_W-1) Y_D = DRAW_ROW; //still inside this row
                else Y_D = NEXT_ROW;

			NEXT_ROW: if(YC != BOX_H-1) Y_D = DRAW_ROW;  //more rows to draw
                else Y_D = NEXT_LIGHT;

            NEXT_LIGHT: if(LC != 3'd4) Y_D = CHECK;   //more lights to check
                else Y_D = WAIT;

            //for results bar (results bar version traffic light)
            ITEM_START: Y_D = DRAW_ITEM; //start drawing results bar

            DRAW_ITEM: if(XC != item_w-1) Y_D = DRAW_ITEM; //still inside row of the item
                else Y_D = NEXT_IROW;

            NEXT_IROW: if(YC != item_h-1) Y_D = DRAW_ITEM; //more rows in this item
                else Y_D = NEXT_ITEM;

            NEXT_ITEM: if(IC != LAST_ITEM) Y_D = DRAW_ITEM; //more items
                else Y_D = WAIT;
            
            default: Y_D = CLEAR;
        endcase
    end

    //-----FSM outputs-----//
    always@(*)
    begin
        //default: do nothing
        write = 1'b0; colour = BLACK;
        Lxc = 1'b0; Lyc = 1'b0; Llc = 1'b0; Lic = 1'b0; 
        Exc = 1'b0; Eyc = 1'b0; Elc = 1'b0; Eic = 1'b0;

        case(y_Q)

            //--------------CLEAR--------------//
            //erase the screen(cover with black pixels)

            CLEAR:
            begin
                write = 1'b1; 
                colour = BLACK; 
                Exc = 1'b1;
                if(XC == 319) //end of a screen row
                begin
                    Lxc = 1'b1; //reset xc to 0
                    Eyc = 1'b1; //increment yc to next row
                end
            end

            //--------------WAIT--------------//
            //prepare the counters
            WAIT:
            begin 
                Lxc = 1'b1; 
                Lyc = 1'b1; 
                Llc = 1'b1; 
            end   //all counters to 0

            //--------------CHECK--------------//
            //prepare to draw one light
            //to draw the next light, set light's xc and yc drawing area to 0
            CHECK:
            begin 
                Lxc = 1'b1; 
                Lyc = 1'b1; 
            end      

            //--------------DRAW_ROW--------------//
            DRAW_ROW:
            begin 
                write = 1'b1;
                Exc = 1'b1;
                colour = light_colour;
            end

            //--------------NEXT_ROW--------------//
            NEXT_ROW:
            begin 
                Lxc = 1'b1;
                Eyc = 1'b1;
            end

            //------------NEXT_LIGHT------------//
            NEXT_LIGHT:
                Elc = 1'b1;


            //items

            //------------ITEM_START------------//
            ITEM_START: //like WAIT for lights
            begin
                Lxc = 1'b1;
                Lyc = 1'b1;
                Lic = 1'b1;
            end

            //------------DRAW_ITEM------------//
            DRAW_ITEM: //results version DRAW_ROW
            begin
                write = 1'b1;
                Exc = 1'b1;
                colour = item_colour;
            end

            //------------NEXT_IROW------------//
            NEXT_IROW:
            begin
                Lxc = 1'b1;
                Eyc = 1'b1;
            end

            //-----------NEXT_ITEM------------//
            NEXT_ITEM:
            begin
                Lxc = 1'b1;
                Lyc = 1'b1;
                Eic = 1'b1;
            end      

        endcase
    end

    //----------state register-------------//
    //remember what is on screen
    always@(posedge CLOCK_50)
    begin
        if(!resetn)
        begin
            y_Q <= WAIT; //changed from clear to wait, no earse

            //pretend all lights are ON, so the first pass draws all 5 grey
            //lights = 0 after reset
            drawn_lights <= 5'b11111;
            target_on <= 1'b0;

            //new, reset 
            s_round <= 2'd0;
            s_p1 <= 6'b0;
            s_p2 <= 6'b0;
            target_on <= 1'b0;
        end
        else
        begin
            y_Q <= Y_D;

            //new, results 
            if(y_Q == ITEM_START) //know what to update
                begin
                s_round <= round;
                s_p1 <= p1_res;
                s_p2 <= p2_res;
            end

            //take a snapshot of the light,
            //so a change in the middle of drawing does not mix colours
            if(y_Q == CHECK)
                target_on <= light_now;

            //this light is now on the screen
            if(y_Q == NEXT_LIGHT)
                //from bit4 to bit0
                drawn_lights[3'd4 - LC] <= target_on;
        end
    end

    //-----pixel position-----//
    wire [8:0] pixel_x;
    wire [7:0] pixel_y;
    assign pixel_x = (y_Q == CLEAR) ? XC :
                     (y_Q == DRAW_ITEM) ? (item_x + XC) :                    //NEW: top bar items
                     (X_START + LC * SPACING + XC);
    assign pixel_y = (y_Q == CLEAR) ? YC :
                     (y_Q == DRAW_ITEM) ? (item_y + YC) :                    //NEW: top bar items
                     (Y_START + YC);

    //-----VGA adapter-----//
    vga_adapter VGA(
        .resetn(resetn),
        .clock(CLOCK_50),
        .color(colour),
        .x(pixel_x),
        .y(pixel_y),
        .write(write),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .VGA_HS(VGA_HS),
        .VGA_VS(VGA_VS),
        .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N),
        .VGA_CLK(VGA_CLK));

		defparam VGA.RESOLUTION = "320x240";
		defparam VGA.BACKGROUND_IMAGE = "./f1_home_320_9.mif";

endmodule

//n-bit up-counter with reset, load, and enable
module Up_count(R, Clock, Resetn, L, E, Q);
    parameter n = 8;
    input [n-1:0] R;
    input Clock, Resetn, E, L;
    output reg [n-1:0] Q;

    always@(posedge Clock)
        if(Resetn == 0)
            Q <= {n{1'b0}};
        else if(L == 1)
            Q <= R;
        else if(E)
            Q <= Q + 1'b1;
endmodule