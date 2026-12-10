`timescale 1ns / 1ps

// Internal physical tub simulator for real-world washing machine operation.
// Water level automatically rises while the inlet valve is open and drops
// while the drain pump is running, unless a supply or drain fault is injected.
module tub_simulator (
    input  wire       clk,
    input  wire       rst,
    input  wire       sec_tick,
    input  wire       valve_open,
    input  wire       pump_on,
    input  wire       water_supply_fault,
    input  wire       drain_block_fault,
    output reg  [1:0] sim_water_level
);

    localparam [2:0] MAX_WATER = 3'd4;

    reg [2:0] water_units;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            water_units <= 3'd0;
        end else if (sec_tick) begin
            if (valve_open && !water_supply_fault && (water_units < MAX_WATER))
                water_units <= water_units + 3'd1;
            else if (pump_on && !drain_block_fault && (water_units > 3'd0))
                water_units <= water_units - 3'd1;
        end
    end

    always @(*) begin
        case (water_units)
            3'd0:    sim_water_level = 2'b00; // Empty
            3'd1:    sim_water_level = 2'b01; // Low
            3'd2,
            3'd3:    sim_water_level = 2'b10; // Normal
            default: sim_water_level = 2'b11; // High / Full (auto-closes valve)
        endcase
    end

endmodule
