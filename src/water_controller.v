`timescale 1ns / 1ps

module water_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       inlet_cmd,
    input  wire       drain_active,
    input  wire [1:0] water_level,
    output reg        valve_open
);

    localparam [1:0] WL_HIGH = 2'b11;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            valve_open <= 1'b0;
        end else begin
            valve_open <= inlet_cmd && !drain_active && (water_level != WL_HIGH);
        end
    end

endmodule
