`timescale 1ns / 1ps

module sensor_manager #(
    parameter integer STABLE_CYCLES = 1_000_000,
    parameter integer MOTOR_GRACE_CYCLES = 300_000_000,
    parameter         LATCH_FAULTS = 1'b1
) (
    input wire clk, rst,
    input wire raw_door_closed, raw_overtemperature, raw_motor_running,
    input wire [1:0] raw_water_level, motor_mode,
    input wire [3:0] state,
    input wire stage_expired,
    output wire door_closed,
    output wire [1:0] water_level,
    output wire warning, fault,
    output reg [4:0] fault_flags
);
    wire overtemperature, motor_fault;
    wire cycle_active = (state >= 4'd3) && (state <= 4'd8);
    wire fill_timeout = stage_expired && (state == 4'd3) && (water_level < 2'b10);
    wire drain_timeout = stage_expired && ((state == 4'd5) || (state == 4'd7)) &&
                         (water_level != 2'b00);

    door_sensor #(.STABLE_CYCLES(STABLE_CYCLES)) door (
        .clk(clk), .rst(rst), .raw_door_closed(raw_door_closed), .door_closed(door_closed)
    );
    water_level_sensor #(.STABLE_CYCLES(STABLE_CYCLES)) water (
        .clk(clk), .rst(rst), .raw_water_level(raw_water_level), .water_level(water_level)
    );
    temperature_sensor #(.STABLE_CYCLES(STABLE_CYCLES)) temperature (
        .clk(clk), .rst(rst), .raw_overtemperature(raw_overtemperature),
        .overtemperature(overtemperature)
    );
    motor_feedback #(.STABLE_CYCLES(STABLE_CYCLES), .GRACE_CYCLES(MOTOR_GRACE_CYCLES)) motor (
        .clk(clk), .rst(rst), .raw_motor_running(raw_motor_running),
        .motor_mode(motor_mode), .motor_fault(motor_fault)
    );

    // Bits 4 through 0: motor, temperature, drain, fill, door.
    wire [4:0] observed_faults = {motor_fault, overtemperature, drain_timeout,
                                  fill_timeout, cycle_active && !door_closed};
    always @(posedge clk or posedge rst) begin
        if (rst)
            fault_flags <= 0;
        else if (LATCH_FAULTS)
            fault_flags <= fault_flags | observed_faults;
        else
            fault_flags <= observed_faults;
    end

    assign fault = LATCH_FAULTS ? (|(fault_flags | observed_faults)) : (|observed_faults);
    assign warning = fault || ((state == 4'd2) && !door_closed);
endmodule
