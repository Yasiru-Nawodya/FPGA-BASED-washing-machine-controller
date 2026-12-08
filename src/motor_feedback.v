`timescale 1ns / 1ps

module motor_feedback #(
    parameter integer STABLE_CYCLES = 1_000_000,
    parameter integer GRACE_CYCLES = 300_000_000
) (
    input wire clk, rst, raw_motor_running,
    input wire [1:0] motor_mode,
    output reg motor_fault
);
    localparam integer COUNT_WIDTH = GRACE_CYCLES > 1 ? $clog2(GRACE_CYCLES) : 1;
    localparam [COUNT_WIDTH-1:0] LAST_COUNT = GRACE_CYCLES - 1;
    wire motor_running;
    wire mismatch = ((motor_mode == 2'b00) && motor_running) ||
                    ((motor_mode == 2'b10) && !motor_running);
    reg [COUNT_WIDTH-1:0] count;

    sensor_filter #(.STABLE_CYCLES(STABLE_CYCLES)) filter (
        .clk(clk), .rst(rst), .raw(raw_motor_running), .value(motor_running),
        .synchronized()
    );

    // Wash mode includes intentional stops. Spin should run once its
    // startup grace period expires, and OFF permits coast-down.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 0;
            motor_fault <= 1'b0;
        end else if (!mismatch) begin
            count <= 0;
            motor_fault <= 1'b0;
        end else if (count == LAST_COUNT) begin
            motor_fault <= 1'b1;
        end else begin
            count <= count + 1'b1;
        end
    end
endmodule
