`timescale 1ns / 1ps

module washing_machine_top #(
    parameter CLK_FREQ = 100_000_000
) (
    input  wire        clk,
    input  wire        btnc,
    input  wire        btnu,
    input  wire        btnd,
    input  wire        btnl,
    input  wire        btnr,
    input  wire [4:0]  sw,
    output wire [12:0] led,
    output wire [7:0]  an,
    output wire [6:0]  seg,
    output wire        dp
);

    wire       button_reset;
    reg        startup_reset = 1'b1;
    wire       rst = startup_reset || button_reset;

    wire       start_pause;
    wire       prog_up;
    wire       prog_down;
    wire       prog_confirm;

    wire       door_closed;
    wire [1:0] water_level;
    wire       sensor_warning;
    wire       sensor_fault;

    wire       timer_load;
    wire       timer_en;
    wire [7:0] stage_time;
    wire [7:0] time_remaining;
    wire       sec_tick;
    wire       timer_done;

    wire       water_inlet;
    wire       drain_pump;
    wire [1:0] motor_mode;
    wire       motor_cw;
    wire       motor_ccw;
    wire       motor_spin;
    wire       motor_running;
    wire [2:0] motor_state;
    wire       valve_open;
    wire       pump_on;

    wire [3:0] state;
    wire [1:0] prog_sel;
    wire       paused;
    wire       cycle_done;
    wire       remaining_valid = (state >= 4'd3) && (state <= 4'd8);
    wire       warning = sensor_warning || sensor_fault;

    always @(posedge clk)
        startup_reset <= 1'b0;

    // Member 4: Button input debouncing
    input_controller u_input (
        .clk          (clk),
        .btnc         (btnc),
        .btnu         (btnu),
        .btnd         (btnd),
        .btnl         (btnl),
        .btnr         (btnr),
        .rst          (button_reset),
        .start_pause  (start_pause),
        .prog_up      (prog_up),
        .prog_down    (prog_down),
        .prog_confirm (prog_confirm)
    );

    // Member 3: Sensors and cycle monitoring
    sensor_manager u_sensors (
        .clk                 (clk),
        .rst                 (rst),
        .raw_door_closed     (sw[0]),
        .raw_water_level     (sw[2:1]),
        .raw_overtemperature (sw[3]),
        .raw_motor_running   (sw[4]),
        .motor_mode          (motor_mode),
        .state               (state),
        .stage_expired       (timer_done && !timer_load && !paused),
        .door_closed         (door_closed),
        .water_level         (water_level),
        .warning             (sensor_warning),
        .fault               (sensor_fault),
        .fault_flags         ()
    );

    // Member 1: Main FSM and programme control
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

    // Member 2: Timing and actuator control
    timer_controller #(
        .CLK_FREQ (CLK_FREQ)
    ) u_timer (
        .clk            (clk),
        .rst            (rst),
        .timer_load     (timer_load),
        .timer_en       (timer_en),
        .stage_time     (stage_time),
        .time_remaining (time_remaining),
        .sec_tick       (sec_tick),
        .timer_done     (timer_done)
    );

    motor_controller u_motor (
        .clk           (clk),
        .rst           (rst),
        .sec_tick      (sec_tick),
        .motor_mode    (motor_mode),
        .motor_cw      (motor_cw),
        .motor_ccw     (motor_ccw),
        .motor_spin    (motor_spin),
        .motor_running (motor_running),
        .motor_state   (motor_state)
    );

    water_controller u_water (
        .clk          (clk),
        .rst          (rst),
        .inlet_cmd    (water_inlet),
        .drain_active (drain_pump),
        .water_level  (water_level),
        .valve_open   (valve_open)
    );

    pump_controller u_pump (
        .clk          (clk),
        .rst          (rst),
        .drain_cmd    (drain_pump),
        .inlet_active (water_inlet),
        .pump_on      (pump_on)
    );

    // Member 4: Status LEDs and 7-segment display
    led_controller u_leds (
        .state      (state),
        .paused     (paused),
        .warning    (warning),
        .cycle_done (cycle_done),
        .led        (led[7:0])
    );

    sevenseg_controller u_display (
        .clk               (clk),
        .rst               (rst),
        .prog_sel          (prog_sel),
        .state             (state),
        .remaining_seconds (time_remaining),
        .remaining_valid   (remaining_valid),
        .an                (an),
        .seg               (seg),
        .dp                (dp)
    );

    // Actuator LEDs (Member 2)
    assign led[8]  = motor_cw;
    assign led[9]  = motor_ccw;
    assign led[10] = motor_spin;
    assign led[11] = valve_open;
    assign led[12] = pump_on;

endmodule
