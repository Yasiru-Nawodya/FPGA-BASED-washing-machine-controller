`timescale 1ns / 1ps

module sevenseg_controller #(
    parameter integer SCAN_CYCLES = 12_500
) (
    input  wire       clk, rst,
    input  wire [1:0] prog_sel,
    input  wire [3:0] state,
    input  wire [7:0] remaining_seconds,
    input  wire       remaining_valid,
    output reg  [7:0] an,
    output reg  [6:0] seg,
    output wire       dp
);
    localparam integer COUNT_WIDTH = (SCAN_CYCLES > 2) ? $clog2(SCAN_CYCLES) : 2;
    localparam [COUNT_WIDTH-1:0] LAST_COUNT = SCAN_CYCLES - 1;
    localparam [3:0] DASH = 4'd12;
    localparam [3:0] BLANK = 4'd15;

    reg [COUNT_WIDTH-1:0] count = 0;
    reg [2:0] digit = 0;
    reg [3:0] glyph;
    wire [6:0] decoded_seg;
    wire [7:0] below_hundred = remaining_seconds >= 8'd200 ? remaining_seconds - 8'd200 :
                               remaining_seconds >= 8'd100 ? remaining_seconds - 8'd100 :
                               remaining_seconds;
    wire [3:0] hundreds = remaining_seconds >= 8'd200 ? 4'd2 :
                          remaining_seconds >= 8'd100 ? 4'd1 : 4'd0;
    wire [3:0] tens = below_hundred / 8'd10;
    wire [3:0] ones = below_hundred % 8'd10;

    assign dp = 1'b1;
    display_decoder decoder (.glyph(glyph), .seg(decoded_seg));

    // AN7 is the leftmost digit. Example: P2 S4 030 (30 seconds).
    always @* begin
        case (digit)
            3'd7: glyph = 4'd10;
            3'd6: glyph = {2'b00, prog_sel} + 4'd1;
            3'd5: glyph = BLANK;
            3'd4: glyph = 4'd11;
            3'd3: glyph = state <= 4'd9 ? state : DASH;
            3'd2: glyph = remaining_valid ? hundreds : DASH;
            3'd1: glyph = remaining_valid ? tens : DASH;
            3'd0: glyph = remaining_valid ? ones : DASH;
            default: glyph = BLANK;
        endcase
    end

    // Leave the anodes off while advancing the index and changing segments.
    // SCAN_CYCLES must be at least 3.
    always @(posedge clk) begin
        if (rst) begin
            count <= 0;
            digit <= 0;
            an <= 8'hff;
            seg <= 7'h7f;
        end else if (count == LAST_COUNT) begin
            count <= 0;
            digit <= digit + 1'b1;
            an <= 8'hff;
        end else begin
            count <= count + 1'b1;
            if (count == 0)
                seg <= decoded_seg;
            if (count == 1)
                an <= ~(8'b00000001 << digit);
        end
    end
endmodule
