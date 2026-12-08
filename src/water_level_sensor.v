`timescale 1ns / 1ps

module water_level_sensor #(
    parameter integer STABLE_CYCLES = 1_000_000
) (
    input wire clk, rst,
    input wire [1:0] raw_water_level,
    output wire [1:0] water_level
);
    // EMPTY=00, LOW=01, NORMAL=10, HIGH=11.
    sensor_filter #(.WIDTH(2), .STABLE_CYCLES(STABLE_CYCLES)) filter (
        .clk(clk), .rst(rst), .raw(raw_water_level), .value(water_level),
        .synchronized()
    );
endmodule
