`timescale 1ns / 1ps

module temperature_sensor #(
    parameter integer STABLE_CYCLES = 1_000_000
) (
    input wire clk, rst, raw_overtemperature,
    output wire overtemperature
);
    // Input is the digital indication from a comparator or demo switch.
    sensor_filter #(.STABLE_CYCLES(STABLE_CYCLES)) filter (
        .clk(clk), .rst(rst), .raw(raw_overtemperature), .value(overtemperature),
        .synchronized()
    );
endmodule
