`timescale 1ns / 1ps

module pump_controller (
    input  wire clk,
    input  wire rst,
    input  wire drain_cmd,
    input  wire inlet_active,
    output reg  pump_on
);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pump_on <= 1'b0;
        end else begin
            pump_on <= drain_cmd && !inlet_active;
        end
    end

endmodule
