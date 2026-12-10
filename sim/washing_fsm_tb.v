`timescale 1ns / 1ps

module washing_fsm_tb;

    reg        clk;
    reg        rst;
    reg        start_pause;
    reg        prog_up;
    reg        prog_down;
    reg        prog_confirm;
    reg        door_closed;
    reg  [1:0] water_level;
    reg        timer_done;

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

    localparam [3:0] S_IDLE           = 4'd0;
    localparam [3:0] S_PROGRAM_SELECT = 4'd1;
    localparam [3:0] S_DOOR_CHECK     = 4'd2;
    localparam [3:0] S_FILL           = 4'd3;
    localparam [3:0] S_WASH           = 4'd4;
    localparam [3:0] S_DRAIN_1        = 4'd5;
    localparam [3:0] S_RINSE          = 4'd6;
    localparam [3:0] S_DRAIN_2        = 4'd7;
    localparam [3:0] S_SPIN           = 4'd8;
    localparam [3:0] S_COMPLETE       = 4'd9;

    localparam [1:0] PROG_QUICK  = 2'd0;
    localparam [1:0] PROG_NORMAL = 2'd1;
    localparam [1:0] PROG_HEAVY  = 2'd2;
    localparam [1:0] PROG_SPIN   = 2'd3;

    localparam [1:0] WL_EMPTY  = 2'b00;
    localparam [1:0] WL_LOW    = 2'b01;
    localparam [1:0] WL_NORMAL = 2'b10;

    localparam [1:0] MOTOR_OFF  = 2'b00;
    localparam [1:0] MOTOR_WASH = 2'b01;
    localparam [1:0] MOTOR_SPIN = 2'b10;

    reg [7:0] sim_cnt;
    integer   errors;

    cycle_controller dut (
        .clk          (clk),
        .rst          (rst),
        .start_pause  (start_pause),
        .prog_up      (prog_up),
        .prog_down    (prog_down),
        .prog_confirm (prog_confirm),
        .door_closed  (door_closed),
        .water_level  (water_level),
        .timer_done   (timer_done),
        .soak_en      (1'b0),
        .extra_rinse_en (1'b0),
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

    // 100 MHz clock (10 ns period)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Simple countdown timer model (1 cycle per demo second)
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sim_cnt    <= 8'd0;
            timer_done <= 1'b0;
        end else if (timer_load) begin
            sim_cnt    <= stage_time;
            timer_done <= 1'b0;
        end else if (timer_en) begin
            if (sim_cnt <= 8'd1) begin
                sim_cnt    <= 8'd0;
                timer_done <= 1'b1;
            end else begin
                sim_cnt <= sim_cnt - 8'd1;
            end
        end
    end

    task do_reset;
        begin
            @(negedge clk);
            rst          = 1'b1;
            start_pause  = 1'b0;
            prog_up      = 1'b0;
            prog_down    = 1'b0;
            prog_confirm = 1'b0;
            repeat (2) @(negedge clk);
            rst = 1'b0;
        end
    endtask

    task pulse_start_pause;
        begin
            @(negedge clk);
            start_pause = 1'b1;
            @(negedge clk);
            start_pause = 1'b0;
        end
    endtask

    task pulse_prog_up;
        begin
            @(negedge clk);
            prog_up = 1'b1;
            @(negedge clk);
            prog_up = 1'b0;
        end
    endtask

    task pulse_prog_down;
        begin
            @(negedge clk);
            prog_down = 1'b1;
            @(negedge clk);
            prog_down = 1'b0;
        end
    endtask

    task pulse_confirm;
        begin
            @(negedge clk);
            prog_confirm = 1'b1;
            @(negedge clk);
            prog_confirm = 1'b0;
        end
    endtask

    task wait_for_state;
        input [3:0]  target;
        input [15:0] max_cycles;
        integer k;
        begin
            k = 0;
            while ((state !== target) && (k < max_cycles)) begin
                @(negedge clk);
                k = k + 1;
            end
            if (state !== target) begin
                $display("FAIL [%0t ns]: expected state %0d, got %0d", $time, target, state);
                errors = errors + 1;
            end
        end
    endtask

    task check_cond;
        input       cond;
        input [8*40-1:0] msg;
        begin
            if (!cond) begin
                $display("FAIL [%0t ns]: %0s", $time, msg);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        errors       = 0;
        rst          = 1'b1;
        start_pause  = 1'b0;
        prog_up      = 1'b0;
        prog_down    = 1'b0;
        prog_confirm = 1'b0;
        door_closed  = 1'b0;
        water_level  = WL_EMPTY;

        do_reset;
        check_cond(state == S_IDLE, "reset state IDLE");
        check_cond(prog_sel == PROG_NORMAL, "default programme Normal");

        // Test 1: Door check, water level check, pause/resume, and full Normal Wash
        $display("--- Test 1: Normal Wash (P2) full cycle ---");
        pulse_start_pause;
        check_cond(state == S_DOOR_CHECK, "enter DOOR_CHECK");

        repeat (3) @(negedge clk);
        check_cond(state == S_DOOR_CHECK, "stay in DOOR_CHECK when door open");
        check_cond(water_inlet == 1'b0, "water_inlet off while door open");

        door_closed = 1'b1;
        water_level = WL_LOW;
        wait_for_state(S_FILL, 5);
        check_cond(water_inlet == 1'b1, "water_inlet on in FILL");
        check_cond(stage_time == 8'd10, "Normal fill time = 10");

        // Water level still LOW after fill timer ends -> must remain in FILL
        repeat (13) @(negedge clk);
        check_cond(state == S_FILL, "wait in FILL until water_level NORMAL");

        water_level = WL_NORMAL;
        wait_for_state(S_WASH, 5);
        check_cond(motor_mode == MOTOR_WASH, "motor WASH mode");
        check_cond(water_inlet == 1'b0, "water_inlet off in WASH");
        check_cond(stage_time == 8'd30, "Normal wash time = 30");

        // Pause and resume during WASH
        repeat (5) @(negedge clk);
        pulse_start_pause;
        check_cond(paused == 1'b1, "paused asserted");
        check_cond(timer_en == 1'b0, "timer stopped while paused");
        check_cond(motor_mode == MOTOR_OFF, "motor off while paused");

        repeat (5) @(negedge clk);
        check_cond(state == S_WASH, "hold WASH while paused");
        pulse_start_pause;
        check_cond(paused == 1'b0, "resumed from pause");
        check_cond(motor_mode == MOTOR_WASH, "motor resumed");

        // Continue through DRAIN_1 -> RINSE -> DRAIN_2 -> SPIN -> COMPLETE
        wait_for_state(S_DRAIN_1, 40);
        check_cond(drain_pump == 1'b1, "drain_pump on in DRAIN_1");
        check_cond(stage_time == 8'd10, "Normal drain 1 time = 10");
        repeat (5) @(negedge clk);
        water_level = WL_EMPTY;

        wait_for_state(S_RINSE, 20);
        check_cond(water_inlet == 1'b1, "water_inlet on in RINSE");
        check_cond(motor_mode == MOTOR_WASH, "motor agitate in RINSE");
        check_cond(stage_time == 8'd20, "Normal rinse time = 20");
        repeat (5) @(negedge clk);
        water_level = WL_NORMAL;

        wait_for_state(S_DRAIN_2, 30);
        check_cond(drain_pump == 1'b1, "drain_pump on in DRAIN_2");
        repeat (5) @(negedge clk);
        water_level = WL_EMPTY;

        wait_for_state(S_SPIN, 20);
        check_cond(motor_mode == MOTOR_SPIN, "motor SPIN mode");
        check_cond(drain_pump == 1'b0, "drain_pump off in SPIN");
        check_cond(stage_time == 8'd20, "Normal spin time = 20");

        wait_for_state(S_COMPLETE, 30);
        check_cond(cycle_done == 1'b1, "cycle_done high in COMPLETE");
        check_cond(motor_mode == MOTOR_OFF, "motor off in COMPLETE");

        pulse_confirm;
        check_cond(state == S_IDLE, "return to IDLE after COMPLETE");

        // Test 2: Quick Wash (P1), Heavy Wash (P3), and mid-cycle Reset
        $display("--- Test 2: Quick Wash (P1), Heavy Wash (P3), and Reset ---");
        pulse_prog_down;
        check_cond(state == S_PROGRAM_SELECT, "enter PROGRAM_SELECT");
        check_cond(prog_sel == PROG_QUICK, "selected P1 Quick Wash");

        pulse_confirm;
        wait_for_state(S_FILL, 5);
        check_cond(stage_time == 8'd6, "Quick fill time = 6");

        do_reset;
        check_cond(state == S_IDLE, "mid-cycle reset to IDLE");

        pulse_prog_up;
        check_cond(prog_sel == PROG_HEAVY, "selected P3 Heavy Wash");
        pulse_confirm;
        wait_for_state(S_FILL, 5);
        check_cond(stage_time == 8'd12, "Heavy fill time = 12");

        water_level = WL_NORMAL;
        wait_for_state(S_WASH, 20);
        check_cond(stage_time == 8'd45, "Heavy wash time = 45");

        do_reset;
        check_cond(state == S_IDLE, "reset after Heavy Wash check");

        // Test 3: Spin Only (P4) skips FILL, WASH, DRAIN, RINSE
        $display("--- Test 3: Spin Only (P4) ---");
        water_level = WL_EMPTY;
        pulse_prog_up;
        pulse_prog_up;
        check_cond(prog_sel == PROG_SPIN, "selected P4 Spin Only");

        pulse_confirm;
        wait_for_state(S_SPIN, 5);
        check_cond(motor_mode == MOTOR_SPIN, "Spin Only enters SPIN directly");
        check_cond(stage_time == 8'd20, "Spin Only time = 20");

        wait_for_state(S_COMPLETE, 30);
        check_cond(cycle_done == 1'b1, "Spin Only completes");

        #20;
        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SIMULATION FINISHED WITH %0d ERROR(S)", errors);

        $finish;
    end

endmodule
