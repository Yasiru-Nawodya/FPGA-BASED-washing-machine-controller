`timescale 1ns / 1ps

module timer_controller_tb;

    localparam CLK_FREQ = 4;

    reg        clk;
    reg        rst;
    reg        timer_load;
    reg        timer_en;
    reg  [7:0] stage_time;

    wire [7:0] time_remaining;
    wire       sec_tick;
    wire       timer_done;

    integer errors;
    integer cycles;
    reg [7:0] saved_time;

    timer_controller #(
        .CLK_FREQ (CLK_FREQ)
    ) dut (
        .clk            (clk),
        .rst            (rst),
        .timer_load     (timer_load),
        .timer_en       (timer_en),
        .stage_time     (stage_time),
        .time_remaining (time_remaining),
        .sec_tick       (sec_tick),
        .timer_done     (timer_done)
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

    task run_stage;
        input [7:0]      duration;
        input [8*24-1:0] label;
        begin
            @(negedge clk);
            stage_time = duration;
            timer_load = 1'b1;
            timer_en   = 1'b0;
            @(negedge clk);
            timer_load = 1'b0;
            timer_en   = 1'b1;

            check_cond(time_remaining == duration, "loaded initial stage_time");
            check_cond(timer_done == 1'b0, "timer_done cleared on load");

            cycles = 0;
            while (!timer_done && (cycles < (duration * CLK_FREQ + 10))) begin
                @(negedge clk);
                cycles = cycles + 1;
            end

            if (timer_done && (cycles == duration * CLK_FREQ) && (time_remaining == 8'd0)) begin
                $display("PASS: %0s (%0d s -> %0d cycles)", label, duration, cycles);
            end else begin
                $display("FAIL: %0s expected %0d cycles, got %0d (done=%b, rem=%0d)",
                         label, duration * CLK_FREQ, cycles, timer_done, time_remaining);
                errors = errors + 1;
            end

            timer_en = 1'b0;
        end
    endtask

    initial begin
        errors     = 0;
        rst        = 1'b1;
        timer_load = 1'b0;
        timer_en   = 1'b0;
        stage_time = 8'd0;

        repeat (2) @(negedge clk);
        rst = 1'b0;

        check_cond(time_remaining == 8'd0, "reset time_remaining = 0");
        check_cond(timer_done == 1'b0, "reset timer_done = 0");

        // Verify all 5 Normal Wash demo durations
        run_stage(8'd10, "FILL");
        run_stage(8'd10, "DRAIN");
        run_stage(8'd20, "RINSE");
        run_stage(8'd20, "SPIN");

        // Verify WASH (30 s) with pause and resume mid-count
        @(negedge clk);
        stage_time = 8'd30;
        timer_load = 1'b1;
        timer_en   = 1'b0;
        @(negedge clk);
        timer_load = 1'b0;
        timer_en   = 1'b1;

        repeat (20) @(negedge clk);
        timer_en   = 1'b0;
        saved_time = time_remaining;
        repeat (12) @(negedge clk);
        check_cond(time_remaining == saved_time, "count held while paused");
        check_cond(timer_done == 1'b0, "timer_done stays 0 while paused");

        timer_en = 1'b1;
        cycles   = 0;
        while (!timer_done && (cycles < 150)) begin
            @(negedge clk);
            cycles = cycles + 1;
        end
        check_cond(timer_done == 1'b1, "WASH finished after resume");
        check_cond(cycles == (30 * CLK_FREQ - 20), "exact remaining cycles after pause");

        #20;
        if (errors == 0)
            $display("TIMER TESTBENCH PASSED");
        else
            $display("TIMER TESTBENCH FAILED WITH %0d ERROR(S)", errors);

        $finish;
    end

endmodule
