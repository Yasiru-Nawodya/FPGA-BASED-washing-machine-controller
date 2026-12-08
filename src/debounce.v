`timescale 1ns / 1ps

module debounce #(
    parameter integer STABLE_CYCLES = 1_000_000
) (
    input  wire clk,
    input  wire button,
    output reg  level = 1'b0,
    output reg  pressed = 1'b0
);
    localparam integer COUNT_WIDTH = (STABLE_CYCLES > 1) ? $clog2(STABLE_CYCLES) : 1;
    localparam [COUNT_WIDTH-1:0] LAST_COUNT = STABLE_CYCLES - 1;
    (* ASYNC_REG = "TRUE" *) reg [1:0] sync = 2'b00;
    reg [COUNT_WIDTH-1:0] count = 0;

    always @(posedge clk) begin
        sync <= {sync[0], button};
        pressed <= 1'b0;
        if (sync[1] == level) begin
            count <= 0;
        end else if (count == LAST_COUNT) begin
            count <= 0;
            level <= sync[1];
            pressed <= sync[1];
        end else begin
            count <= count + 1'b1;
        end
    end
endmodule
