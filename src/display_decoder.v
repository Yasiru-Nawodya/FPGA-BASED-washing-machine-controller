`timescale 1ns / 1ps

module display_decoder (
    input  wire [4:0] glyph,
    output reg  [6:0] seg
);
    // Active-low segments in {G,F,E,D,C,B,A} order.
    always @* begin
        case (glyph)
            5'd0:  seg = 7'b1000000; // 0
            5'd1:  seg = 7'b1111001; // 1
            5'd2:  seg = 7'b0100100; // 2
            5'd3:  seg = 7'b0110000; // 3
            5'd4:  seg = 7'b0011001; // 4
            5'd5:  seg = 7'b0010010; // 5
            5'd6:  seg = 7'b0000010; // 6
            5'd7:  seg = 7'b1111000; // 7
            5'd8:  seg = 7'b0000000; // 8
            5'd9:  seg = 7'b0010000; // 9
            5'd10: seg = 7'b0001000; // A
            5'd11: seg = 7'b1000110; // C
            5'd12: seg = 7'b0100001; // d
            5'd13: seg = 7'b0000110; // E
            5'd14: seg = 7'b0001110; // F
            5'd15: seg = 7'b0001001; // H
            5'd16: seg = 7'b1111001; // I
            5'd17: seg = 7'b1000111; // L
            5'd18: seg = 7'b0101011; // n
            5'd19: seg = 7'b0100011; // o
            5'd20: seg = 7'b1000000; // O
            5'd21: seg = 7'b0001100; // P
            5'd22: seg = 7'b0101111; // r
            5'd23: seg = 7'b0010010; // S
            5'd24: seg = 7'b0000111; // t
            5'd25: seg = 7'b1000001; // U
            default: seg = 7'b1111111; // Blank
        endcase
    end
endmodule
