`timescale 1ns / 1ps

module sevenseg_controller #(
    parameter integer SCAN_CYCLES = 12_500
) (
    input  wire       clk,
    input  wire       rst,
    input  wire [1:0] prog_sel,
    input  wire [3:0] state,
    input  wire       paused,
    input  wire       door_open,
    input  wire       fault,
    input  wire [4:0] fault_flags,
    input  wire [7:0] remaining_seconds,
    input  wire       remaining_valid,
    output reg  [7:0] an,
    output reg  [6:0] seg,
    output wire       dp
);
    localparam integer COUNT_WIDTH = (SCAN_CYCLES > 2) ? $clog2(SCAN_CYCLES) : 2;
    localparam [COUNT_WIDTH-1:0] LAST_COUNT = SCAN_CYCLES - 1;

    // Glyph codes matching display_decoder.v
    localparam [4:0] CH_A     = 5'd10;
    localparam [4:0] CH_C     = 5'd11;
    localparam [4:0] CH_d     = 5'd12;
    localparam [4:0] CH_E     = 5'd13;
    localparam [4:0] CH_F     = 5'd14;
    localparam [4:0] CH_H     = 5'd15;
    localparam [4:0] CH_I     = 5'd16;
    localparam [4:0] CH_L     = 5'd17;
    localparam [4:0] CH_n     = 5'd18;
    localparam [4:0] CH_o     = 5'd19;
    localparam [4:0] CH_O     = 5'd20;
    localparam [4:0] CH_P     = 5'd21;
    localparam [4:0] CH_r     = 5'd22;
    localparam [4:0] CH_S     = 5'd23;
    localparam [4:0] CH_t     = 5'd24;
    localparam [4:0] CH_U     = 5'd25;
    localparam [4:0] CH_BLANK = 5'd31;

    reg [COUNT_WIDTH-1:0] count = 0;
    reg [2:0] digit = 0;
    reg [4:0] ch7, ch6, ch5, ch4, ch3, ch2, ch1, ch0;
    reg [4:0] glyph;
    wire [6:0] decoded_seg;

    wire [7:0] clamped_sec = (remaining_seconds > 8'd99) ? 8'd99 : remaining_seconds;
    wire [4:0] tens = {1'b0, (clamped_sec / 8'd10)};
    wire [4:0] ones = {1'b0, (clamped_sec % 8'd10)};
    wire [4:0] prog_num = {3'b000, prog_sel} + 5'd1;

    assign dp = 1'b1;
    display_decoder decoder (.glyph(glyph), .seg(decoded_seg));

    // Real-word messages on the 8-digit display (AN7 leftmost -> AN0 rightmost):
    //   Faults:     Hot  Err / FILL Err / drn  Err / SPIn Err / Err  StP
    //   Door open:  doorOPEn
    //   Paused:     PAUSE 15
    //   Idle:       IdLE  P2
    //   Select:     FASt  P1 / Std   P2 / HArd  P3 / SPIn  P4
    //   Fill:       FILL  06
    //   Wash:       CLEAn 15
    //   Drain:      drAIn 06
    //   Rinse:      rInSE 10
    //   Spin:       SPIn  10
    //   Complete:     donE
    always @* begin
        ch7 = CH_BLANK; ch6 = CH_BLANK; ch5 = CH_BLANK; ch4 = CH_BLANK;
        ch3 = CH_BLANK; ch2 = CH_BLANK; ch1 = CH_BLANK; ch0 = CH_BLANK;

        if (fault && fault_flags[3]) begin        // Priority 1: Overtemperature (SW3) -> Hot  Err
            ch7 = CH_H; ch6 = CH_o; ch5 = CH_t;
            ch2 = CH_E; ch1 = CH_r; ch0 = CH_r;
        end else if (door_open) begin             // Priority 2: Door Open (SW0=0) -> doorOPEn
            ch7 = CH_d; ch6 = CH_o; ch5 = CH_o; ch4 = CH_r;
            ch3 = CH_O; ch2 = CH_P; ch1 = CH_E; ch0 = CH_n;
        end else if (fault && fault_flags[1]) begin // Priority 3: Water Supply Cut (SW1) -> FILL Err
            ch7 = CH_F; ch6 = CH_I; ch5 = CH_L; ch4 = CH_L;
            ch2 = CH_E; ch1 = CH_r; ch0 = CH_r;
        end else if (fault && fault_flags[2]) begin // Priority 4: Drain Blocked (SW2) -> drn  Err
            ch7 = CH_d; ch6 = CH_r; ch5 = CH_n;
            ch2 = CH_E; ch1 = CH_r; ch0 = CH_r;
        end else if (fault && fault_flags[4]) begin // Priority 5: Motor Jammed (SW4) -> SPIn Err
            ch7 = CH_S; ch6 = CH_P; ch5 = CH_I; ch4 = CH_n;
            ch2 = CH_E; ch1 = CH_r; ch0 = CH_r;
        end else if (fault) begin                 // Fallback generic fault -> Err  StP
            ch7 = CH_E; ch6 = CH_r; ch5 = CH_r;
            ch2 = CH_S; ch1 = CH_t; ch0 = CH_P;
        end else if (paused && remaining_valid) begin
            ch7 = CH_P; ch6 = CH_A; ch5 = CH_U; ch4 = CH_S; ch3 = CH_E;
            ch2 = CH_BLANK; ch1 = tens; ch0 = ones;
        end else begin
            case (state)
                4'd0: begin // IdLE  P1..P4
                    ch7 = CH_I; ch6 = CH_d; ch5 = CH_L; ch4 = CH_E;
                    ch1 = CH_P; ch0 = prog_num;
                end

                4'd1: begin // Programme name + P1..P4
                    case (prog_sel)
                        2'd0: begin ch7 = CH_F; ch6 = CH_A; ch5 = CH_S; ch4 = CH_t; end // FASt
                        2'd1: begin ch7 = CH_S; ch6 = CH_t; ch5 = CH_d; end             // Std
                        2'd2: begin ch7 = CH_H; ch6 = CH_A; ch5 = CH_r; ch4 = CH_d; end // HArd
                        2'd3: begin ch7 = CH_S; ch6 = CH_P; ch5 = CH_I; ch4 = CH_n; end // SPIn
                    endcase
                    ch1 = CH_P; ch0 = prog_num;
                end

                4'd2: begin // Door check
                    ch7 = CH_d; ch6 = CH_o; ch5 = CH_o; ch4 = CH_r;
                    ch3 = CH_O; ch2 = CH_P; ch1 = CH_E; ch0 = CH_n;
                end

                4'd3: begin // FILL  06
                    ch7 = CH_F; ch6 = CH_I; ch5 = CH_L; ch4 = CH_L;
                    ch1 = tens; ch0 = ones;
                end

                4'd10: begin // SoAP  08 (Pre-Soak stage)
                    ch7 = CH_S; ch6 = CH_o; ch5 = CH_A; ch4 = CH_P;
                    ch1 = tens; ch0 = ones;
                end

                4'd4: begin // CLEAn 15
                    ch7 = CH_C; ch6 = CH_L; ch5 = CH_E; ch4 = CH_A; ch3 = CH_n;
                    ch1 = tens; ch0 = ones;
                end

                4'd5,
                4'd7: begin // drAIn 06
                    ch7 = CH_d; ch6 = CH_r; ch5 = CH_A; ch4 = CH_I; ch3 = CH_n;
                    ch1 = tens; ch0 = ones;
                end

                4'd6: begin // rInSE 10
                    ch7 = CH_r; ch6 = CH_I; ch5 = CH_n; ch4 = CH_S; ch3 = CH_E;
                    ch1 = tens; ch0 = ones;
                end

                4'd8: begin // SPIn  10
                    ch7 = CH_S; ch6 = CH_P; ch5 = CH_I; ch4 = CH_n;
                    ch1 = tens; ch0 = ones;
                end

                4'd9: begin //   donE
                    ch5 = CH_d; ch4 = CH_o; ch3 = CH_n; ch2 = CH_E;
                end

                default: begin
                    ch7 = CH_I; ch6 = CH_d; ch5 = CH_L; ch4 = CH_E;
                end
            endcase
        end
    end

    always @* begin
        case (digit)
            3'd7: glyph = ch7;
            3'd6: glyph = ch6;
            3'd5: glyph = ch5;
            3'd4: glyph = ch4;
            3'd3: glyph = ch3;
            3'd2: glyph = ch2;
            3'd1: glyph = ch1;
            3'd0: glyph = ch0;
            default: glyph = CH_BLANK;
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
