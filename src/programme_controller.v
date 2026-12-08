`timescale 1ns / 1ps

module programme_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       sel_enable,
    input  wire       prog_up,
    input  wire       prog_down,
    output reg  [1:0] prog_sel,
    output reg  [7:0] fill_time,
    output reg  [7:0] wash_time,
    output reg  [7:0] drain_time,
    output reg  [7:0] rinse_time,
    output reg  [7:0] spin_time,
    output reg        spin_only
);

    localparam [1:0] PROG_QUICK  = 2'd0;
    localparam [1:0] PROG_NORMAL = 2'd1;
    localparam [1:0] PROG_HEAVY  = 2'd2;
    localparam [1:0] PROG_SPIN   = 2'd3;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            prog_sel <= PROG_NORMAL;
        end else if (sel_enable) begin
            if (prog_up && !prog_down)
                prog_sel <= prog_sel + 2'd1;
            else if (prog_down && !prog_up)
                prog_sel <= prog_sel - 2'd1;
        end
    end

    always @(*) begin
        case (prog_sel)
            PROG_QUICK: begin
                fill_time  = 8'd6;
                wash_time  = 8'd15;
                drain_time = 8'd6;
                rinse_time = 8'd10;
                spin_time  = 8'd10;
                spin_only  = 1'b0;
            end
            PROG_NORMAL: begin
                fill_time  = 8'd10;
                wash_time  = 8'd30;
                drain_time = 8'd10;
                rinse_time = 8'd20;
                spin_time  = 8'd20;
                spin_only  = 1'b0;
            end
            PROG_HEAVY: begin
                fill_time  = 8'd12;
                wash_time  = 8'd45;
                drain_time = 8'd12;
                rinse_time = 8'd25;
                spin_time  = 8'd25;
                spin_only  = 1'b0;
            end
            PROG_SPIN: begin
                fill_time  = 8'd0;
                wash_time  = 8'd0;
                drain_time = 8'd0;
                rinse_time = 8'd0;
                spin_time  = 8'd20;
                spin_only  = 1'b1;
            end
            default: begin
                fill_time  = 8'd10;
                wash_time  = 8'd30;
                drain_time = 8'd10;
                rinse_time = 8'd20;
                spin_time  = 8'd20;
                spin_only  = 1'b0;
            end
        endcase
    end

endmodule
