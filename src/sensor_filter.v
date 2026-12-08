`timescale 1ns / 1ps

// Qualify a switch value only after the entire synchronized bus settles.
module sensor_filter #(
    parameter integer WIDTH = 1,
    parameter integer STABLE_CYCLES = 1_000_000,
    parameter FAST_CLEAR = 1'b0
) (
    input wire clk, rst,
    input wire [WIDTH-1:0] raw,
    output reg [WIDTH-1:0] value,
    output wire [WIDTH-1:0] synchronized
);
    localparam integer COUNT_WIDTH = STABLE_CYCLES > 1 ? $clog2(STABLE_CYCLES) : 1;
    localparam [COUNT_WIDTH-1:0] LAST_COUNT = STABLE_CYCLES - 1;

    (* ASYNC_REG = "TRUE" *) reg [WIDTH-1:0] sync_first = 0, sync_second = 0;
    reg [WIDTH-1:0] candidate;
    reg [COUNT_WIDTH-1:0] count;

    assign synchronized = sync_second;

    always @(posedge clk) begin
        sync_first <= raw;
        sync_second <= sync_first;
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            candidate <= 0;
            count <= 0;
            value <= 0;
        end else if (FAST_CLEAR && (sync_second == 0)) begin
            candidate <= 0;
            count <= 0;
            value <= 0;
        end else if (sync_second != candidate) begin
            candidate <= sync_second;
            count <= 0;
            if (STABLE_CYCLES == 1)
                value <= sync_second;
        end else if (candidate != value) begin
            if (count == LAST_COUNT - 1'b1) begin
                value <= candidate;
                count <= 0;
            end else begin
                count <= count + 1'b1;
            end
        end
    end
endmodule
