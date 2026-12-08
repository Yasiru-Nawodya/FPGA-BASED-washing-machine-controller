`timescale 1ns / 1ps

module washing_machine_top (
    input  wire       clk,
    input  wire       btnc,
    input  wire       btnu,
    input  wire       btnd,
    input  wire       btnl,
    input  wire       btnr,
    input  wire [2:0] sw,
    output wire [7:0] led
);

    // Sensor and timer signals (to be driven by Members 2 and 3 during integration)
    wire       door_closed;
    wire [1:0] water_level;
    wire       timer_done;

    // Interconnect wires between Member 1 FSM and Members 2 and 4
    wire       timer_load;
    wire       timer_en;
    wire [7:0] stage_time;
    wire       water_inlet;
    wire       drain_pump;
    wire [1:0] motor_mode;
    wire [3:0] state;
    wire [1:0] prog_sel;
    wire       paused;
    wire       cycle_done;

    assign door_closed = sw[0];
    assign water_level = sw[2:1];
    assign timer_done  = 1'b0;

    cycle_controller u_cycle_ctrl (
        .clk          (clk),
        .rst          (btnl),
        .start_pause  (btnc),
        .prog_up      (btnu),
        .prog_down    (btnd),
        .prog_confirm (btnr),
        .door_closed  (door_closed),
        .water_level  (water_level),
        .timer_done   (timer_done),
        .timer_load   (timer_load),
        .timer_en     (timer_en),
        .stage_time   (stage_time),
        .water_inlet  (water_inlet),
        .drain_pump   (drain_pump),
        .motor_mode   (motor_mode),
        .state        (state),
        .prog_sel     (prog_sel),
        .paused       (paused),
        .cycle_done   (cycle_done)
    );

    // Basic Phase 1 LED mapping (replaced by led_controller from Member 4)
    assign led[0] = 1'b1;
    assign led[1] = (state == 4'd3);
    assign led[2] = (state == 4'd4);
    assign led[3] = (state == 4'd6);
    assign led[4] = (state == 4'd5) || (state == 4'd7);
    assign led[5] = (state == 4'd8);
    assign led[6] = paused;
    assign led[7] = cycle_done;

endmodule
