`timescale 1ns / 1ps

module display_decoder (
    input  wire [3:0] glyph,
    output reg  [6:0] seg
);
    // Active-low segments in {G,F,E,D,C,B,A} order.
    always @* begin
        case (glyph)
            4'd0:  seg = 7'b1000000;
            4'd1:  seg = 7'b1111001;
            4'd2:  seg = 7'b0100100;
            4'd3:  seg = 7'b0110000;
            4'd4:  seg = 7'b0011001;
            4'd5:  seg = 7'b0010010;
            4'd6:  seg = 7'b0000010;
            4'd7:  seg = 7'b1111000;
            4'd8:  seg = 7'b0000000;
            4'd9:  seg = 7'b0010000;
            4'd10: seg = 7'b0001100; // P
            4'd11: seg = 7'b0010010; // S
            4'd12: seg = 7'b0111111; // Dash
            default: seg = 7'b1111111;
        endcase
    end
endmodule
