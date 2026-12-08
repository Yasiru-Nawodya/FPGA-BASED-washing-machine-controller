`timescale 1ns / 1ps

module door_sensor #(
    parameter integer STABLE_CYCLES = 1_000_000
) (
    input wire clk, rst, raw_door_closed,
    output wire door_closed
);
    wire qualified_closed, synchronized_closed;

    sensor_filter #(.STABLE_CYCLES(STABLE_CYCLES), .FAST_CLEAR(1'b1)) filter (
        .clk(clk), .rst(rst), .raw(raw_door_closed), .value(qualified_closed),
        .synchronized(synchronized_closed)
    );

    // React to a synchronized opening immediately and qualify every closing.
    assign door_closed = synchronized_closed && qualified_closed;
endmodule
