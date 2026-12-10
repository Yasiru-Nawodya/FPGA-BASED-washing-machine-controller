`timescale 1ns / 1ps

module cycle_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire       start_pause,
    input  wire       prog_up,
    input  wire       prog_down,
    input  wire       prog_confirm,
    input  wire       door_closed,
    input  wire [1:0] water_level,
    input  wire       timer_done,
    input  wire       soak_en,
    input  wire       extra_rinse_en,
    output wire       timer_load,
    output wire       timer_en,
    output wire [7:0] stage_time,
    output wire       water_inlet,
    output wire       drain_pump,
    output wire [1:0] motor_mode,
    output wire [3:0] state,
    output wire [1:0] prog_sel,
    output wire       paused,
    output wire       cycle_done
);

    wire [7:0] fill_time;
    wire [7:0] wash_time;
    wire [7:0] drain_time;
    wire [7:0] rinse_time;
    wire [7:0] spin_time;
    wire       spin_only;
    wire       prog_sel_en;
    wire       prog_select_req;

    assign prog_select_req = prog_up | prog_down;

    programme_controller u_prog_ctrl (
        .clk        (clk),
        .rst        (rst),
        .sel_enable (prog_sel_en),
        .prog_up    (prog_up),
        .prog_down  (prog_down),
        .prog_sel   (prog_sel),
        .fill_time  (fill_time),
        .wash_time  (wash_time),
        .drain_time (drain_time),
        .rinse_time (rinse_time),
        .spin_time  (spin_time),
        .spin_only  (spin_only)
    );

    washing_fsm u_fsm (
        .clk             (clk),
        .rst             (rst),
        .start_pause     (start_pause),
        .prog_select_req (prog_select_req),
        .prog_confirm    (prog_confirm),
        .door_closed     (door_closed),
        .water_level     (water_level),
        .timer_done      (timer_done),
        .spin_only       (spin_only),
        .soak_en         (soak_en),
        .extra_rinse_en  (extra_rinse_en),
        .fill_time       (fill_time),
        .wash_time       (wash_time),
        .drain_time      (drain_time),
        .rinse_time      (rinse_time),
        .spin_time       (spin_time),
        .state           (state),
        .paused          (paused),
        .timer_load      (timer_load),
        .timer_en        (timer_en),
        .stage_time      (stage_time),
        .water_inlet     (water_inlet),
        .drain_pump      (drain_pump),
        .motor_mode      (motor_mode),
        .cycle_done      (cycle_done),
        .prog_sel_en     (prog_sel_en)
    );

endmodule
