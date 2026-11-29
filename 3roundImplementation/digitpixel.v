// digitpixel.v
//
// ROLE: same as hexdisplay.v turn digits -> 7 segments, 
//       draw pixel inside a small digit box:, text colour (on = 1) or background (on = 0)

// segment names (like the labs):     5 x 9 box
//        a                           .aaa.     row 0
//      f   b                         f...b     rows 1-3
//        g                           .ggg.     row 4
//      e   c                         e...c     rows 5-7
//        d                           .ddd.     row 8

module digitpixel(value, dx, dy, on):

    input [1:0] value;  //round number: 1, 2, 3
    input [2:0] dx; //column
    input [3:0] dy; //row
    output on;//1 = draw text colour here

    //--7 segments display code (active-high)---//
    reg [6:0] seg;
    always@(*)
    begin
        case(value)
            2'd1: 
                seg = 7'b0000110; //b c
            2'd2: 
                seg = 7'b1011011; //a b g e d
            2'd3: 
                seg = 7'b1001111;   //a b g c d
            default: seg = 7'b0000000; //blank
        endcase
    end

   //-----pixels-----//
    wire [6:0] here;
    assign here[0] = (dy == 0) && (dx >= 1 && dx <= 3);   //a: top
    assign here[1] = (dx == 4) && (dy >= 1 && dy <= 3);   //b: top right
    assign here[2] = (dx == 4) && (dy >= 5 && dy <= 7);   //c: bottom right
    assign here[3] = (dy == 8) && (dx >= 1 && dx <= 3);   //d: bottom
    assign here[4] = (dx == 0) && (dy >= 5 && dy <= 7);   //e: bottom left
    assign here[5] = (dx == 0) && (dy >= 1 && dy <= 3);   //f: top left
    assign here[6] = (dy == 4) && (dx >= 1 && dx <= 3);   //g: middle

    //
    assign on = |(here & seg); //colout it if it is current stroke and matches the digit

endmodule
