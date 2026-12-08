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
    output wire [12:0] led
);

    wire       door_closed;
    wire [1:0] water_level;
    wire       sensor_warning;
    wire       sensor_fault;
    reg        startup_reset = 1'b1;
    wire       rst = btnl || startup_reset;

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

    always @(posedge clk)
        startup_reset <= 1'b0;

    // Member 3: Sensors and Cycle Monitoring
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

    // Member 1: Main FSM and Programme Control
    cycle_controller u_cycle_ctrl (
        .clk          (clk),
        .rst          (rst),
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

    // Member 2: Timing and Actuator Control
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

    assign led[0]  = 1'b1;
    assign led[1]  = (state == 4'd3);
    assign led[2]  = (state == 4'd4);
    assign led[3]  = (state == 4'd6);
    assign led[4]  = (state == 4'd5) || (state == 4'd7);
    assign led[5]  = (state == 4'd8);
    assign led[6]  = paused || sensor_warning || sensor_fault;
    assign led[7]  = cycle_done;
    assign led[8]  = motor_cw;
    assign led[9]  = motor_ccw;
    assign led[10] = motor_spin;
    assign led[11] = valve_open;
    assign led[12] = pump_on;

endmodule
