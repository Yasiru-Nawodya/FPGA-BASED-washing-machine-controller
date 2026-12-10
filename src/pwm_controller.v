`timescale 1ns / 1ps

// Hardware PWM generator for variable motor speed and RGB status LED dimming.
// At 100 MHz, 12-bit counter -> ~24.4 kHz PWM (completely flicker-free).
module pwm_controller (
    input  wire       clk,
    input  wire       rst,
    input  wire [3:0] state,
    input  wire [2:0] motor_state,
    input  wire       active_fault,
    input  wire       door_open,
    input  wire       paused,
    output wire       motor_pwm,
    output wire       led16_r,
    output wire       led16_g,
    output wire       led16_b
);

    localparam [3:0] S_FILL     = 4'd3;
    localparam [3:0] S_WASH     = 4'd4;
    localparam [3:0] S_DRAIN_1  = 4'd5;
    localparam [3:0] S_RINSE    = 4'd6;
    localparam [3:0] S_DRAIN_2  = 4'd7;
    localparam [3:0] S_SPIN     = 4'd8;
    localparam [3:0] S_COMPLETE = 4'd9;
    localparam [3:0] S_SOAK     = 4'd10;

    localparam [2:0] M_SPIN_START = 3'd5;
    localparam [2:0] M_SPIN_RUN   = 3'd6;

    // 12-bit PWM counter (~24.4 kHz at 100 MHz); upper 8 bits give 0..255 duty resolution.
    reg [11:0] pwm_cnt = 12'd0;
    wire [7:0] pwm_phase = pwm_cnt[11:4];

    always @(posedge clk or posedge rst) begin
        if (rst)
            pwm_cnt <= 12'd0;
        else
            pwm_cnt <= pwm_cnt + 12'd1;
    end

    // Variable motor speed duty cycle (0..255):
    //   Soak (gentle):    25% (64/256)
    //   Wash / Rinse:     65% (166/256)
    //   Spin ramp-up:     50% (128/256)
    //   High-speed Spin: 100% (255)
    reg [7:0] motor_duty;
    always @(*) begin
        if (state == S_SOAK)
            motor_duty = 8'd64;
        else if (motor_state == M_SPIN_RUN)
            motor_duty = 8'd255;
        else if (motor_state == M_SPIN_START)
            motor_duty = 8'd128;
        else
            motor_duty = 8'd166;
    end

    assign motor_pwm = (motor_duty == 8'd255) ? 1'b1 : (pwm_phase < motor_duty);

    // RGB LED (LD16) dimmed to ~18% (46/256) for rich, non-glaring colors on Nexys A7:
    //   Red:     Active Fault
    //   Yellow:  Paused or Door Open
    //   Blue:    Fill / Drain
    //   Cyan:    Soak / Wash / Rinse
    //   Purple:  Spin
    //   Green:   Complete
    //   Off:     Idle / Program Select
    wire rgb_pwm = (pwm_phase < 8'd46);
    reg r_en, g_en, b_en;

    always @(*) begin
        r_en = 1'b0;
        g_en = 1'b0;
        b_en = 1'b0;

        if (active_fault) begin
            r_en = 1'b1;                           // Red: Fault
        end else if (door_open || paused) begin
            r_en = 1'b1; g_en = 1'b1;              // Yellow: Door Open / Paused
        end else begin
            case (state)
                S_FILL, S_DRAIN_1, S_DRAIN_2: begin
                    b_en = 1'b1;                   // Blue: Fill / Drain
                end
                S_SOAK, S_WASH, S_RINSE: begin
                    g_en = 1'b1; b_en = 1'b1;      // Cyan: Soak / Wash / Rinse
                end
                S_SPIN: begin
                    r_en = 1'b1; b_en = 1'b1;      // Magenta/Purple: Spin
                end
                S_COMPLETE: begin
                    g_en = 1'b1;                   // Green: Complete
                end
                default: begin
                    // Off in Idle / Select
                end
            endcase
        end
    end

    assign led16_r = r_en && rgb_pwm;
    assign led16_g = g_en && rgb_pwm;
    assign led16_b = b_en && rgb_pwm;

endmodule
