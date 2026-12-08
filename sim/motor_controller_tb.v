`timescale 1ns / 1ps

module motor_controller_tb;

    reg        clk;
    reg        rst;
    reg        sec_tick;
    reg  [1:0] motor_mode;

    wire       motor_cw;
    wire       motor_ccw;
    wire       motor_spin;
    wire       motor_running;
    wire [2:0] motor_state;

    localparam [1:0] MOTOR_OFF  = 2'b00;
    localparam [1:0] MOTOR_WASH = 2'b01;
    localparam [1:0] MOTOR_SPIN = 2'b10;

    localparam [2:0] M_STOP       = 3'd0;
    localparam [2:0] M_WASH_CW    = 3'd1;
    localparam [2:0] M_WASH_STOP1 = 3'd2;
    localparam [2:0] M_WASH_CCW   = 3'd3;
    localparam [2:0] M_WASH_STOP2 = 3'd4;
    localparam [2:0] M_SPIN_START = 3'd5;
    localparam [2:0] M_SPIN_RUN   = 3'd6;

    integer errors;

    motor_controller #(
        .WASH_RUN_SEC   (8'd4),
        .WASH_STOP_SEC  (8'd2),
        .SPIN_START_SEC (8'd2)
    ) dut (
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

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_cond;
        input            cond;
        input [8*40-1:0] msg;
        begin
            if (!cond) begin
                $display("FAIL [%0t ns]: %0s", $time, msg);
                errors = errors + 1;
            end
        end
    endtask

    task send_ticks;
        input [7:0] n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(negedge clk);
                sec_tick = 1'b1;
                @(negedge clk);
                sec_tick = 1'b0;
            end
        end
    endtask

    initial begin
        errors     = 0;
        rst        = 1'b1;
        sec_tick   = 1'b0;
        motor_mode = MOTOR_OFF;

        repeat (2) @(negedge clk);
        rst = 1'b0;

        check_cond(motor_state == M_STOP, "reset state M_STOP");
        check_cond(motor_running == 1'b0, "motor stopped after reset");

        // Test 1: Wash sequence CW -> STOP -> CCW -> STOP -> CW
        $display("--- Test 1: Washing sequence ---");
        @(negedge clk);
        motor_mode = MOTOR_WASH;
        @(negedge clk);
        check_cond(motor_state == M_WASH_CW, "enter M_WASH_CW");
        check_cond(motor_cw && !motor_ccw && motor_running, "CW outputs active");

        send_ticks(8'd4);
        check_cond(motor_state == M_WASH_STOP1, "enter M_WASH_STOP1");
        check_cond(!motor_cw && !motor_ccw && !motor_running, "motor paused in STOP1");

        send_ticks(8'd2);
        check_cond(motor_state == M_WASH_CCW, "enter M_WASH_CCW");
        check_cond(motor_ccw && !motor_cw && motor_running, "CCW outputs active");

        send_ticks(8'd4);
        check_cond(motor_state == M_WASH_STOP2, "enter M_WASH_STOP2");
        check_cond(!motor_running, "motor paused in STOP2");

        send_ticks(8'd2);
        check_cond(motor_state == M_WASH_CW, "repeat back to M_WASH_CW");

        // Stop between wash and spin
        @(negedge clk);
        motor_mode = MOTOR_OFF;
        @(negedge clk);
        check_cond(motor_state == M_STOP, "return to M_STOP on OFF");

        // Test 2: Spin sequence START -> SPIN -> STOP
        $display("--- Test 2: Spinning sequence ---");
        @(negedge clk);
        motor_mode = MOTOR_SPIN;
        @(negedge clk);
        check_cond(motor_state == M_SPIN_START, "enter M_SPIN_START");
        check_cond(motor_cw && !motor_spin && motor_running, "spin start active");

        send_ticks(8'd2);
        check_cond(motor_state == M_SPIN_RUN, "enter M_SPIN_RUN");
        check_cond(motor_spin && !motor_cw && motor_running, "high-speed spin active");

        send_ticks(8'd5);
        check_cond(motor_state == M_SPIN_RUN, "stay in M_SPIN_RUN");

        @(negedge clk);
        motor_mode = MOTOR_OFF;
        @(negedge clk);
        check_cond(motor_state == M_STOP, "stop after spin");
        check_cond(!motor_spin && !motor_running, "all spin outputs off");

        #20;
        if (errors == 0)
            $display("MOTOR TESTBENCH PASSED");
        else
            $display("MOTOR TESTBENCH FAILED WITH %0d ERROR(S)", errors);

        $finish;
    end

endmodule
