`timescale 1ns / 1ps

module washing_machine_top #(
    parameter integer CLK_FREQ           = 100_000_000,
    parameter integer DEBOUNCE_CYCLES    = 1_000_000,
    parameter integer STABLE_CYCLES      = 1_000_000,
    parameter integer MOTOR_GRACE_CYCLES = 300_000_000,
    parameter integer SCAN_CYCLES        = 12_500,
    parameter integer BAUD_RATE          = 115_200,
    parameter integer HEARTBEAT_CYCLES   = 200_000_000
) (
    input  wire        clk,
    input  wire        btnc,
    input  wire        btnu,
    input  wire        btnd,
    input  wire        btnl,
    input  wire        btnr,
    input  wire [6:0]  sw,
    output wire [15:0] led,
    output wire        led16_r,
    output wire        led16_g,
    output wire        led16_b,
    output wire [7:0]  an,
    output wire [6:0]  seg,
    output wire        dp,
    output wire        uart_tx
);

    wire       button_reset;
    reg        startup_reset = 1'b1;
    wire       rst = startup_reset || button_reset;

    wire       start_pause;
    wire       prog_up;
    wire       prog_down;
    wire       prog_confirm;

    wire       door_closed;
    wire [1:0] sim_water_level;
    wire [1:0] water_level;
    wire       water_supply_fault;
    wire       drain_block_fault;
    wire       motor_jam_fault;
    wire       soak_en;
    wire       extra_rinse_en;
    wire       sensor_warning;
    wire       sensor_fault;
    wire [4:0] sensor_fault_flags;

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
    wire       motor_pwm;
    wire       valve_open;
    wire       pump_on;

    wire [3:0] state;
    wire [1:0] prog_sel;
    wire       paused;
    wire       cycle_done;

    wire       cycle_active      = ((state >= 4'd3) && (state <= 4'd8)) || (state == 4'd10);
    wire       remaining_valid   = cycle_active;
    wire       door_open_wait    = (state == 4'd2) && !door_closed;
    wire       door_open_pause   = cycle_active && !door_closed;
    wire       door_open_alert   = door_open_wait || door_open_pause;

    // Live, auto-recovering fault conditions (SW0..SW4)
    wire       fill_err          = ((state == 4'd3) || (state == 4'd6)) && water_supply_fault;
    wire       drain_err         = ((state == 4'd5) || (state == 4'd7)) && drain_block_fault;
    wire       motor_err         = ((state == 4'd4) || (state == 4'd6) || (state == 4'd8) || (state == 4'd10)) && motor_jam_fault;
    wire       overtemp_err      = sensor_fault_flags[3];

    wire [4:0] active_fault_flags = {
        motor_err || sensor_fault_flags[4],
        overtemp_err,
        drain_err || sensor_fault_flags[2],
        fill_err  || sensor_fault_flags[1],
        1'b0
    };
    wire       active_fault      = |active_fault_flags;
    wire       halt_actuators    = active_fault || door_open_pause;
    wire       warning           = sensor_warning || active_fault || door_open_alert;
    wire [1:0] safe_motor_mode   = halt_actuators ? 2'b00 : motor_mode;
    wire       sim_motor_running = motor_running && !motor_jam_fault;

    always @(posedge clk)
        startup_reset <= 1'b0;

    // Member 4: Button input debouncing
    input_controller #(
        .DEBOUNCE_CYCLES (DEBOUNCE_CYCLES)
    ) u_input (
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

    // SW0: Door sensor (1 = Closed, 0 = Open -> pauses safely and resumes on close)
    door_sensor #(
        .STABLE_CYCLES (STABLE_CYCLES)
    ) u_door (
        .clk             (clk),
        .rst             (rst),
        .raw_door_closed (sw[0]),
        .door_closed     (door_closed)
    );

    // SW1, SW2, SW4: Filtered fault condition switches
    sensor_filter #(.WIDTH(1), .STABLE_CYCLES(STABLE_CYCLES)) u_supply_fault_sw (
        .clk(clk), .rst(rst), .raw(sw[1]), .value(water_supply_fault), .synchronized()
    );
    sensor_filter #(.WIDTH(1), .STABLE_CYCLES(STABLE_CYCLES)) u_drain_fault_sw (
        .clk(clk), .rst(rst), .raw(sw[2]), .value(drain_block_fault), .synchronized()
    );
    sensor_filter #(.WIDTH(1), .STABLE_CYCLES(STABLE_CYCLES)) u_motor_fault_sw (
        .clk(clk), .rst(rst), .raw(sw[4]), .value(motor_jam_fault), .synchronized()
    );

    // SW5 (Pre-Soak) & SW6 (Extra Rinse): Filtered advanced wash options
    sensor_filter #(.WIDTH(1), .STABLE_CYCLES(STABLE_CYCLES)) u_soak_sw (
        .clk(clk), .rst(rst), .raw(sw[5]), .value(soak_en), .synchronized()
    );
    sensor_filter #(.WIDTH(1), .STABLE_CYCLES(STABLE_CYCLES)) u_extra_rinse_sw (
        .clk(clk), .rst(rst), .raw(sw[6]), .value(extra_rinse_en), .synchronized()
    );

    // Internal real-world tub water simulator (auto-fills with valve, auto-drains with pump)
    tub_simulator u_tub (
        .clk                (clk),
        .rst                (rst),
        .sec_tick           (sec_tick),
        .valve_open         (valve_open),
        .pump_on            (pump_on),
        .water_supply_fault (water_supply_fault),
        .drain_block_fault  (drain_block_fault),
        .sim_water_level    (sim_water_level)
    );

    // Member 3: Sensor monitoring in live auto-recovery mode (LATCH_FAULTS = 0)
    sensor_manager #(
        .STABLE_CYCLES      (STABLE_CYCLES),
        .MOTOR_GRACE_CYCLES (MOTOR_GRACE_CYCLES),
        .LATCH_FAULTS       (1'b0)
    ) u_sensors (
        .clk                 (clk),
        .rst                 (rst),
        .raw_door_closed     (1'b1),
        .raw_water_level     (sim_water_level),
        .raw_overtemperature (sw[3]),
        .raw_motor_running   (sim_motor_running),
        .motor_mode          (safe_motor_mode),
        .state               (state),
        .stage_expired       (timer_done && !timer_load && !paused && !halt_actuators),
        .door_closed         (),
        .water_level         (water_level),
        .warning             (sensor_warning),
        .fault               (sensor_fault),
        .fault_flags         (sensor_fault_flags)
    );

    // Member 1: Main FSM and programme control (extended with Pre-Soak & Extra Rinse)
    cycle_controller u_cycle_ctrl (
        .clk            (clk),
        .rst            (rst),
        .start_pause    (start_pause && !halt_actuators),
        .prog_up        (prog_up),
        .prog_down      (prog_down),
        .prog_confirm   (prog_confirm && !halt_actuators),
        .door_closed    (door_closed && !active_fault),
        .water_level    (water_level),
        .timer_done     (timer_done && !halt_actuators),
        .soak_en        (soak_en),
        .extra_rinse_en (extra_rinse_en),
        .timer_load     (timer_load),
        .timer_en       (timer_en),
        .stage_time     (stage_time),
        .water_inlet    (water_inlet),
        .drain_pump     (drain_pump),
        .motor_mode     (motor_mode),
        .state          (state),
        .prog_sel       (prog_sel),
        .paused         (paused),
        .cycle_done     (cycle_done)
    );

    // Member 2: Timing and actuator control
    timer_controller #(
        .CLK_FREQ (CLK_FREQ)
    ) u_timer (
        .clk            (clk),
        .rst            (rst),
        .timer_load     (timer_load),
        .timer_en       (timer_en && !halt_actuators),
        .stage_time     (stage_time),
        .time_remaining (time_remaining),
        .sec_tick       (sec_tick),
        .timer_done     (timer_done)
    );

    motor_controller u_motor (
        .clk           (clk),
        .rst           (rst),
        .sec_tick      (sec_tick),
        .motor_mode    (safe_motor_mode),
        .motor_cw      (motor_cw),
        .motor_ccw     (motor_ccw),
        .motor_spin    (motor_spin),
        .motor_running (motor_running),
        .motor_state   (motor_state)
    );

    water_controller u_water (
        .clk          (clk),
        .rst          (rst),
        .inlet_cmd    (water_inlet && !halt_actuators),
        .drain_active (drain_pump && !halt_actuators),
        .water_level  (water_level),
        .valve_open   (valve_open)
    );

    pump_controller u_pump (
        .clk          (clk),
        .rst          (rst),
        .drain_cmd    (drain_pump && !halt_actuators),
        .inlet_active (water_inlet && !halt_actuators),
        .pump_on      (pump_on)
    );

    // Hardware PWM motor speed control + RGB status LED (LD16)
    pwm_controller u_pwm (
        .clk          (clk),
        .rst          (rst),
        .state        (state),
        .motor_state  (motor_state),
        .active_fault (active_fault),
        .door_open    (door_open_alert),
        .paused       (paused),
        .motor_pwm    (motor_pwm),
        .led16_r      (led16_r),
        .led16_g      (led16_g),
        .led16_b      (led16_b)
    );

    // Member 4: Status LEDs (LD0-LD7) and real-word 7-segment display
    led_controller u_leds (
        .state      (state),
        .paused     (paused),
        .warning    (warning),
        .cycle_done (cycle_done),
        .led        (led[7:0])
    );

    sevenseg_controller #(
        .SCAN_CYCLES (SCAN_CYCLES)
    ) u_display (
        .clk               (clk),
        .rst               (rst),
        .prog_sel          (prog_sel),
        .state             (state),
        .paused            (paused),
        .door_open         (door_open_alert),
        .fault             (active_fault),
        .fault_flags       (active_fault_flags),
        .remaining_seconds (time_remaining),
        .remaining_valid   (remaining_valid),
        .an                (an),
        .seg               (seg),
        .dp                (dp)
    );

    // 115200-baud UART live status logger for PuTTY (pin D4)
    uart_status_logger #(
        .CLK_FREQ         (CLK_FREQ),
        .BAUD_RATE        (BAUD_RATE),
        .HEARTBEAT_CYCLES (HEARTBEAT_CYCLES)
    ) u_uart (
        .clk             (clk),
        .rst             (rst),
        .prog_sel        (prog_sel),
        .state           (state),
        .time_remaining  (time_remaining),
        .remaining_valid (remaining_valid),
        .water_level     (water_level),
        .motor_state     (motor_state),
        .fault_flags     (active_fault_flags),
        .active_fault    (active_fault),
        .door_open       (door_open_alert),
        .paused          (paused),
        .uart_tx         (uart_tx)
    );

    // PWM-modulated Motor LEDs (LD8-LD10) & Valve/Pump LEDs (LD11-LD12)
    assign led[8]  = motor_cw   && motor_pwm;
    assign led[9]  = motor_ccw  && motor_pwm;
    assign led[10] = motor_spin && motor_pwm;
    assign led[11] = valve_open;
    assign led[12] = pump_on;

    // Door Lock & Live Tub Water Level Gauge LEDs (LD13-LD15)
    assign led[13] = cycle_active && door_closed && !active_fault; // Door Locked
    assign led[14] = (water_level >= 2'b01);                       // Water >= Low
    assign led[15] = (water_level >= 2'b10);                       // Water >= Normal/Full

endmodule
