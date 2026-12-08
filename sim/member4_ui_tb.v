`timescale 1ns / 1ps

module member4_ui_tb;
    reg clk = 0;
    always #5 clk = ~clk;

    reg [4:0] buttons = 0;
    wire rst;
    wire [3:0] presses;
    integer pulse_counts [0:3];
    integer index;
    integer button_index;
    reg [3:0] state = 4;
    reg paused = 0, warning = 0, cycle_done = 0;
    reg [7:0] seconds = 255;
    reg valid = 1;
    wire [7:0] led, an;
    wire [6:0] seg;
    wire dp;

    input_controller #(.DEBOUNCE_CYCLES(3)) inputs (
        .clk(clk), .btnc(buttons[0]), .btnu(buttons[1]), .btnd(buttons[2]),
        .btnl(buttons[4]), .btnr(buttons[3]), .rst(rst), .start_pause(presses[0]),
        .prog_up(presses[1]), .prog_down(presses[2]), .prog_confirm(presses[3])
    );
    led_controller leds (.state(state), .paused(paused), .warning(warning),
                         .cycle_done(cycle_done), .led(led));
    sevenseg_controller #(.SCAN_CYCLES(4)) display (
        .clk(clk), .rst(rst), .prog_sel(2'd1), .state(state),
        .remaining_seconds(seconds), .remaining_valid(valid), .an(an), .seg(seg), .dp(dp)
    );

    always @(posedge clk)
        for (index = 0; index < 4; index = index + 1)
            if (presses[index]) pulse_counts[index] = pulse_counts[index] + 1;

    task check_digit;
        input [7:0] expected_an;
        input [6:0] expected_seg;
        integer ticks;
        begin
            ticks = 0;
            while ((an !== expected_an) && (ticks < 32)) begin
                @(negedge clk);
                ticks = ticks + 1;
            end
            if (an !== expected_an || seg !== expected_seg || dp !== 1'b1)
                $fatal(1, "Bad display digit %h: an=%h seg=%h", expected_an, an, seg);
            @(negedge clk);
        end
    endtask

    initial begin
        for (button_index = 0; button_index < 4; button_index = button_index + 1)
            pulse_counts[button_index] = 0;

        for (button_index = 0; button_index < 4; button_index = button_index + 1) begin
            @(negedge clk) buttons[button_index] = 1;
            @(negedge clk) buttons[button_index] = 0;
            repeat (7) @(negedge clk);
            if (pulse_counts[button_index] != 0) $fatal(1, "Bounce generated a pulse");
            buttons[button_index] = 1;
            repeat (14) @(negedge clk);
            if (pulse_counts[button_index] != 1) $fatal(1, "Held button pulse count");
            buttons[button_index] = 0;
            repeat (7) @(negedge clk);
            buttons[button_index] = 1;
            repeat (7) @(negedge clk);
            if (pulse_counts[button_index] != 2) $fatal(1, "Second press was lost");
            buttons[button_index] = 0;
        end

        buttons[4] = 1;
        repeat (12) @(negedge clk);
        if (rst !== 1'b1 || an !== 8'hff) $fatal(1, "Reset should stay asserted");
        buttons[4] = 0;
        repeat (7) @(negedge clk);
        if (rst !== 1'b0) $fatal(1, "Reset did not release");

        if (led !== 8'h05) $fatal(1, "Wash LED");
        check_digit(8'h7f, 7'h0c); // P
        check_digit(8'hbf, 7'h24); // Programme 2
        check_digit(8'hdf, 7'h7f); // Blank
        check_digit(8'hef, 7'h12); // S
        check_digit(8'hf7, 7'h19); // Stage 4
        check_digit(8'hfb, 7'h24); // 255 hundreds
        check_digit(8'hfd, 7'h12);
        check_digit(8'hfe, 7'h12);

        valid = 0;
        check_digit(8'hfb, 7'h3f);
        check_digit(8'hfd, 7'h3f);
        check_digit(8'hfe, 7'h3f);
        warning = 1;
        state = 2;
        @(negedge clk);
        if (led !== 8'h41) $fatal(1, "Warning LED");
        warning = 0;
        paused = 1;
        state = 7;
        @(negedge clk);
        if (led !== 8'h51) $fatal(1, "Drain and pause LEDs");
        paused = 0;
        cycle_done = 1;
        state = 9;
        @(negedge clk);
        if (led !== 8'h81) $fatal(1, "Complete LED");
        $display("PASS: Member 4 buttons, reset, LEDs and display");
        $finish;
    end
endmodule
