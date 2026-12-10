`timescale 1ns / 1ps

module washing_machine_top_tb;

    reg        clk  = 1'b0;
    reg        btnc = 1'b0;
    reg        btnu = 1'b0;
    reg        btnd = 1'b0;
    reg        btnl = 1'b0;
    reg        btnr = 1'b0;
    reg  [6:0] sw   = 7'b0000000;
    wire [15:0] led;
    wire        led16_r, led16_g, led16_b;
    wire [7:0]  an;
    wire [6:0]  seg;
    wire        dp;
    wire        uart_tx;

    always #5 clk = ~clk;

    washing_machine_top #(
        .CLK_FREQ           (80),
        .DEBOUNCE_CYCLES    (3),
        .STABLE_CYCLES      (3),
        .MOTOR_GRACE_CYCLES (240),
        .SCAN_CYCLES        (4),
        .BAUD_RATE          (40),
        .HEARTBEAT_CYCLES   (500)
    ) dut (
        .clk     (clk),
        .btnc    (btnc),
        .btnu    (btnu),
        .btnd    (btnd),
        .btnl    (btnl),
        .btnr    (btnr),
        .sw      (sw),
        .led     (led),
        .led16_r (led16_r),
        .led16_g (led16_g),
        .led16_b (led16_b),
        .an      (an),
        .seg     (seg),
        .dp      (dp),
        .uart_tx (uart_tx)
    );

    task press_btnc;
        begin
            btnc = 1'b1; repeat (6) @(posedge clk);
            btnc = 1'b0; repeat (6) @(posedge clk);
        end
    endtask

    task press_btnd;
        begin
            btnd = 1'b1; repeat (6) @(posedge clk);
            btnd = 1'b0; repeat (6) @(posedge clk);
        end
    endtask

    task press_btnl;
        begin
            btnl = 1'b1; repeat (6) @(posedge clk);
            btnl = 1'b0; repeat (6) @(posedge clk);
        end
    endtask

    task verify_all_32_sw_combos;
        input [3:0] expected_state;
        integer c;
        reg exp_hot, exp_door, exp_fill, exp_drain, exp_motor, exp_halt;
        reg [4:0] exp_ch7;
        begin
            for (c = 0; c < 32; c = c + 1) begin
                sw[4:0] = c[4:0];
                repeat (10) @(posedge clk);

                if (dut.state !== expected_state) begin
                    $display("FAIL: State drifted during 32-combo check! expected=%0d got=%0d", expected_state, dut.state);
                    $finish;
                end

                exp_hot   = sw[3];
                exp_door  = ((expected_state == 4'd2) || (expected_state >= 4'd3 && expected_state <= 4'd8) || (expected_state == 4'd10)) && !sw[0];
                exp_fill  = ((expected_state == 4'd3) || (expected_state == 4'd6)) && sw[1];
                exp_drain = ((expected_state == 4'd5) || (expected_state == 4'd7)) && sw[2];
                exp_motor = ((expected_state == 4'd4) || (expected_state == 4'd6) || (expected_state == 4'd8) || (expected_state == 4'd10)) && sw[4];
                exp_halt  = exp_hot || exp_door || exp_fill || exp_drain || exp_motor;

                if (led[6] !== exp_halt) begin
                    $display("FAIL [state=%0d sw=%b]: led[6]=%b expected=%b", expected_state, sw[4:0], led[6], exp_halt);
                    $finish;
                end
                if (exp_halt && (led[8] || led[9] || led[10] || led[11] || led[12])) begin
                    $display("FAIL [state=%0d sw=%b]: Actuator stayed ON during halt!", expected_state, sw[4:0]);
                    $finish;
                end

                if (exp_hot)        exp_ch7 = 5'd15;
                else if (exp_door)  exp_ch7 = 5'd12;
                else if (exp_fill)  exp_ch7 = 5'd14;
                else if (exp_drain) exp_ch7 = 5'd12;
                else if (exp_motor) exp_ch7 = 5'd23;
                else begin
                    case (expected_state)
                        4'd0:  exp_ch7 = 5'd16;
                        4'd3:  exp_ch7 = 5'd14;
                        4'd4:  exp_ch7 = 5'd11;
                        4'd5:  exp_ch7 = 5'd12;
                        4'd6:  exp_ch7 = 5'd22;
                        4'd7:  exp_ch7 = 5'd12;
                        4'd8:  exp_ch7 = 5'd23;
                        4'd10: exp_ch7 = 5'd23; // SoAP
                        default: exp_ch7 = 5'd31;
                    endcase
                end
                if (dut.u_display.ch7 !== exp_ch7) begin
                    $display("FAIL [state=%0d sw=%b]: ch7=%0d expected=%0d", expected_state, sw[4:0], dut.u_display.ch7, exp_ch7);
                    $finish;
                end
            end

            sw[4:0] = (expected_state == 4'd0) ? 5'b00000 : 5'b00001;
            repeat (10) @(posedge clk);
            if (led[6] !== 1'b0 || dut.active_fault !== 1'b0) begin
                $display("FAIL [state=%0d]: Did not auto-recover!", expected_state);
                $finish;
            end
            $display("PASS [state=%0d]: All 32 sw[4:0] combos + auto-recovery verified", expected_state);
        end
    endtask

    integer wait_cnt;
    integer rinse_visits;
    reg [3:0] prev_state;
    reg [7:0] rx_byte;
    integer   bit_i, char_i;
    reg [7:0] uart_buf [0:77];

    // Capture one UART byte (CLKS_PER_BIT = 80/40 = 2 clocks per bit)
    task recv_uart_byte;
        output [7:0] b;
        integer k;
        begin
            // Wait for start bit (falling edge to 0)
            wait (uart_tx === 1'b0);
            @(posedge clk); // middle/end of start bit
            for (k = 0; k < 8; k = k + 1) begin
                repeat (2) @(posedge clk);
                b[k] = uart_tx;
            end
            repeat (2) @(posedge clk); // stop bit
            if (uart_tx !== 1'b1) begin
                $display("FAIL: UART framing error (stop bit != 1)");
                $finish;
            end
        end
    endtask

    initial begin
        // Verify initial UART line transmitted after startup reset!
        for (char_i = 0; char_i < 78; char_i = char_i + 1) begin
            recv_uart_byte(rx_byte);
            uart_buf[char_i] = rx_byte;
        end
        if (uart_buf[0] !== "[" || uart_buf[1] !== "P" || uart_buf[2] !== "2" ||
            uart_buf[19] !== "I" || uart_buf[20] !== "D" || uart_buf[76] !== 8'h0D || uart_buf[77] !== 8'h0A) begin
            $display("FAIL: Unexpected UART header: %c%c%c state=%c%c crlf=%h%h",
                     uart_buf[0], uart_buf[1], uart_buf[2], uart_buf[19], uart_buf[20], uart_buf[76], uart_buf[77]);
            $finish;
        end
        $display("PASS [UART]: Decoded 78-byte ASCII frame starting with [P2 ... STATE: IDLE ... CRLF]");

        repeat (10) @(posedge clk);

        // Part 1: Verify standard flow (SW5=0, SW6=0) + all 32 switch combos across stages
        verify_all_32_sw_combos(4'd0);
        press_btnd(); // P1 FASt
        press_btnc();
        sw = 7'b0000001;
        repeat (10) @(posedge clk);

        verify_all_32_sw_combos(4'd3);
        wait_cnt = 0; while (dut.state !== 4'd4 && wait_cnt < 1000) begin @(posedge clk); wait_cnt = wait_cnt + 1; end
        verify_all_32_sw_combos(4'd4);
        wait_cnt = 0; while (dut.state !== 4'd5 && wait_cnt < 2000) begin @(posedge clk); wait_cnt = wait_cnt + 1; end
        verify_all_32_sw_combos(4'd5);
        wait_cnt = 0; while (dut.state !== 4'd6 && wait_cnt < 1000) begin @(posedge clk); wait_cnt = wait_cnt + 1; end
        verify_all_32_sw_combos(4'd6);
        wait_cnt = 0; while (dut.state !== 4'd8 && wait_cnt < 2500) begin @(posedge clk); wait_cnt = wait_cnt + 1; end
        verify_all_32_sw_combos(4'd8);
        wait_cnt = 0; while (dut.state !== 4'd9 && wait_cnt < 1500) begin @(posedge clk); wait_cnt = wait_cnt + 1; end
        if (dut.state !== 4'd9 || led[7] !== 1'b1) begin $display("FAIL: Standard cycle did not finish"); $finish; end
        $display("PASS [STANDARD]: All 192 switch combos + standard cycle verified");

        // Part 2: Verify Advanced Flow (SW5=1 Pre-Soak + SW6=1 Extra Rinse + PWM + RGB)!
        sw = 7'b1100001; // SW6=1 Extra Rinse, SW5=1 Pre-Soak, SW0=1 Door Closed
        press_btnl();
        press_btnd(); // P1 FASt
        press_btnc();

        // Must enter S3 FILL -> S10 SoAP (Pre-Soak, 25% PWM duty=64)
        wait_cnt = 0;
        while (dut.state !== 4'd10 && wait_cnt < 1000) begin @(posedge clk); wait_cnt = wait_cnt + 1; end
        if (dut.state !== 4'd10 || dut.u_pwm.motor_duty !== 8'd64 || dut.u_display.ch7 !== 5'd23) begin
            $display("FAIL: Pre-Soak S10 SoAP / 25%% PWM failed, state=%0d duty=%0d", dut.state, dut.u_pwm.motor_duty);
            $finish;
        end
        $display("PASS [ADV-SOAK]: Entered S10 SoAP with 25%% gentle PWM (duty=64)");

        // Track rinse visits all the way to S9 donE — with SW6=1 must visit S6 RINSE twice!
        rinse_visits = 0;
        prev_state = dut.state;
        wait_cnt = 0;
        while (dut.state !== 4'd9 && wait_cnt < 9000) begin
            @(posedge clk);
            if (dut.state == 4'd6 && prev_state != 4'd6)
                rinse_visits = rinse_visits + 1;
            prev_state = dut.state;
            wait_cnt = wait_cnt + 1;
        end
        if (dut.state !== 4'd9 || rinse_visits !== 2 || dut.u_pwm.g_en !== 1'b1 || dut.u_pwm.r_en !== 1'b0) begin
            $display("FAIL: Extra Rinse / Green RGB failed, state=%0d rinse_visits=%0d rgb=%b%b%b",
                     dut.state, rinse_visits, dut.u_pwm.r_en, dut.u_pwm.g_en, dut.u_pwm.b_en);
            $finish;
        end
        $display("PASS [ADV-RINSE & RGB]: Executed 2 full Rinse+Drain passes & finished with Green RGB!");
        $display("PASS: ALL ADVANCED ENHANCEMENTS + 192 SWITCH COMBINATIONS VERIFIED!");
        $finish;
    end

endmodule
