`timescale 1ns / 1ps

module sensor_manager_tb;
    reg clk = 0;
    always #5 clk = ~clk;

    reg rst = 0;
    reg raw_door = 0, raw_hot = 0, raw_motor = 0, stage_expired = 0;
    reg [1:0] raw_water = 0, motor_mode = 0;
    reg [3:0] state = 0;
    wire door_closed, warning, fault;
    wire [1:0] water_level;
    wire [4:0] fault_flags;

    sensor_manager #(.STABLE_CYCLES(3), .MOTOR_GRACE_CYCLES(8)) dut (
        .clk(clk), .rst(rst), .raw_door_closed(raw_door), .raw_water_level(raw_water),
        .raw_overtemperature(raw_hot), .raw_motor_running(raw_motor),
        .motor_mode(motor_mode), .state(state), .stage_expired(stage_expired),
        .door_closed(door_closed), .water_level(water_level), .warning(warning),
        .fault(fault), .fault_flags(fault_flags)
    );

    task reset_case;
        begin
            rst = 1;
            state = 0;
            raw_door = 0;
            raw_water = 0;
            raw_hot = 0;
            raw_motor = 0;
            motor_mode = 0;
            stage_expired = 0;
            repeat (6) @(negedge clk);
            rst = 0;
            if (fault !== 1'b0 || fault_flags !== 5'b0) $fatal(1, "Reset failed");
        end
    endtask

    task expect_fault;
        input [4:0] expected_flags;
        begin
            if (fault_flags !== expected_flags || fault !== 1'b1 || warning !== 1'b1)
                $fatal(1, "Expected fault %b, got %b", expected_flags, fault_flags);
        end
    endtask

    initial begin
        @(negedge clk);
        reset_case;
        state = 2;
        #1;
        if (!warning || fault) $fatal(1, "Open door during door check is a warning");
        @(negedge clk);
        raw_door = 1;
        @(negedge clk);
        raw_door = 0;
        repeat (6) @(negedge clk);
        if (door_closed) $fatal(1, "Door bounce was accepted");
        raw_door = 1;
        raw_water = 2'b10;
        repeat (6) @(negedge clk);
        if (!door_closed || warning || water_level !== 2'b10)
            $fatal(1, "Stable door and water inputs were not accepted");

        raw_water = 2'b11;
        @(negedge clk);
        raw_water = 2'b01;
        repeat (3) @(negedge clk);
        if (water_level !== 2'b10) $fatal(1, "Transient water level was accepted");
        repeat (4) @(negedge clk);
        if (water_level !== 2'b01) $fatal(1, "Stable water level was not accepted");

        state = 4;
        raw_door = 0;
        repeat (2) @(negedge clk);
        if (door_closed || !fault) $fatal(1, "Door opening was delayed");
        raw_door = 1;
        repeat (2) @(negedge clk);
        if (door_closed) $fatal(1, "Brief opening bypassed requalification");
        repeat (5) @(negedge clk);
        if (!door_closed) $fatal(1, "Stable reclose was not accepted");
        expect_fault(5'b00001);

        reset_case;
        raw_door = 1;
        repeat (6) @(negedge clk);
        state = 3;
        stage_expired = 1;
        @(negedge clk);
        expect_fault(5'b00010);

        reset_case;
        raw_door = 1;
        raw_water = 2'b10;
        repeat (6) @(negedge clk);
        state = 3;
        stage_expired = 1;
        @(negedge clk);
        if (fault) $fatal(1, "Successful fill flagged a timeout");
        state = 7;
        @(negedge clk);
        expect_fault(5'b00100);

        reset_case;
        raw_hot = 1;
        repeat (7) @(negedge clk);
        expect_fault(5'b01000);

        reset_case;
        motor_mode = 2'b01;
        repeat (12) @(negedge clk);
        if (fault) $fatal(1, "Expected wash stops triggered a motor fault");
        motor_mode = 2'b10;
        raw_motor = 1;
        repeat (12) @(negedge clk);
        if (fault) $fatal(1, "Normal spin startup triggered a motor fault");
        raw_motor = 0;
        repeat (15) @(negedge clk);
        expect_fault(5'b10000);

        reset_case;
        raw_motor = 1;
        repeat (6) @(negedge clk);
        if (fault) $fatal(1, "Motor fault asserted during coast-down grace");
        repeat (9) @(negedge clk);
        expect_fault(5'b10000);
        $display("PASS: Member 3 sensor qualification and fault monitoring");
        $finish;
    end
endmodule
