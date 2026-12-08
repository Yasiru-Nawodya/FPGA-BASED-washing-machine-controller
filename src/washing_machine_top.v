`timescale 1ns / 1ps

module washing_machine_top (
    input  wire       clk,
    input  wire       btnc,
    input  wire       btnu,
    input  wire       btnd,
    input  wire       btnl,
    input  wire       btnr,
    input  wire [2:0] sw,
    output wire [7:0] led,
    output wire [7:0] an,
    output wire [6:0] seg,
    output wire       dp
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
    wire       rst, start_pause, prog_up, prog_down, prog_confirm;
    wire       button_reset;
    reg        startup_reset = 1'b1;
    wire [7:0] remaining_seconds;
    wire       remaining_valid;
    wire       warning;

    assign door_closed = sw[0];
    assign water_level = sw[2:1];
    assign timer_done  = 1'b0;

    // Connect the live timer and sensor fault signals during team integration.
    assign remaining_seconds = 8'd0;
    assign remaining_valid = 1'b0;
    assign warning = (state == 4'd2) && !door_closed;
    assign rst = startup_reset || button_reset;

    always @(posedge clk)
        startup_reset <= 1'b0;

    input_controller u_input (
        .clk(clk), .btnc(btnc), .btnu(btnu), .btnd(btnd), .btnl(btnl), .btnr(btnr),
        .rst(button_reset), .start_pause(start_pause), .prog_up(prog_up),
        .prog_down(prog_down), .prog_confirm(prog_confirm)
    );

    cycle_controller u_cycle_ctrl (
        .clk          (clk),
        .rst          (rst),
        .start_pause  (start_pause),
        .prog_up      (prog_up),
        .prog_down    (prog_down),
        .prog_confirm (prog_confirm),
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

    led_controller u_leds (
        .state(state), .paused(paused), .warning(warning),
        .cycle_done(cycle_done), .led(led)
    );

    sevenseg_controller u_display (
        .clk(clk), .rst(rst), .prog_sel(prog_sel), .state(state),
        .remaining_seconds(remaining_seconds), .remaining_valid(remaining_valid),
        .an(an), .seg(seg), .dp(dp)
    );

endmodule
