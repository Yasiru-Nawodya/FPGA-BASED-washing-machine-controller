`timescale 1ns / 1ps

module motor_controller #(
    parameter [7:0] WASH_RUN_SEC   = 8'd4,
    parameter [7:0] WASH_STOP_SEC  = 8'd2,
    parameter [7:0] SPIN_START_SEC = 8'd2
) (
    input  wire       clk,
    input  wire       rst,
    input  wire       sec_tick,
    input  wire [1:0] motor_mode,
    output reg        motor_cw,
    output reg        motor_ccw,
    output reg        motor_spin,
    output reg        motor_running,
    output reg  [2:0] motor_state
);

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

    reg [7:0] sec_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            motor_state <= M_STOP;
            sec_cnt     <= 8'd0;
        end else if (motor_mode == MOTOR_OFF) begin
            motor_state <= M_STOP;
            sec_cnt     <= 8'd0;
        end else if (motor_mode == MOTOR_WASH) begin
            case (motor_state)
                M_WASH_CW: begin
                    if (sec_tick) begin
                        if (sec_cnt >= WASH_RUN_SEC - 8'd1) begin
                            motor_state <= M_WASH_STOP1;
                            sec_cnt     <= 8'd0;
                        end else begin
                            sec_cnt <= sec_cnt + 8'd1;
                        end
                    end
                end

                M_WASH_STOP1: begin
                    if (sec_tick) begin
                        if (sec_cnt >= WASH_STOP_SEC - 8'd1) begin
                            motor_state <= M_WASH_CCW;
                            sec_cnt     <= 8'd0;
                        end else begin
                            sec_cnt <= sec_cnt + 8'd1;
                        end
                    end
                end

                M_WASH_CCW: begin
                    if (sec_tick) begin
                        if (sec_cnt >= WASH_RUN_SEC - 8'd1) begin
                            motor_state <= M_WASH_STOP2;
                            sec_cnt     <= 8'd0;
                        end else begin
                            sec_cnt <= sec_cnt + 8'd1;
                        end
                    end
                end

                M_WASH_STOP2: begin
                    if (sec_tick) begin
                        if (sec_cnt >= WASH_STOP_SEC - 8'd1) begin
                            motor_state <= M_WASH_CW;
                            sec_cnt     <= 8'd0;
                        end else begin
                            sec_cnt <= sec_cnt + 8'd1;
                        end
                    end
                end

                default: begin
                    motor_state <= M_WASH_CW;
                    sec_cnt     <= 8'd0;
                end
            endcase
        end else if (motor_mode == MOTOR_SPIN) begin
            case (motor_state)
                M_SPIN_START: begin
                    if (sec_tick) begin
                        if (sec_cnt >= SPIN_START_SEC - 8'd1) begin
                            motor_state <= M_SPIN_RUN;
                            sec_cnt     <= 8'd0;
                        end else begin
                            sec_cnt <= sec_cnt + 8'd1;
                        end
                    end
                end

                M_SPIN_RUN: begin
                    motor_state <= M_SPIN_RUN;
                end

                default: begin
                    motor_state <= M_SPIN_START;
                    sec_cnt     <= 8'd0;
                end
            endcase
        end else begin
            motor_state <= M_STOP;
            sec_cnt     <= 8'd0;
        end
    end

    always @(*) begin
        motor_cw      = 1'b0;
        motor_ccw     = 1'b0;
        motor_spin    = 1'b0;
        motor_running = 1'b0;

        case (motor_state)
            M_WASH_CW: begin
                motor_cw      = 1'b1;
                motor_running = 1'b1;
            end

            M_WASH_CCW: begin
                motor_ccw     = 1'b1;
                motor_running = 1'b1;
            end

            M_SPIN_START: begin
                motor_cw      = 1'b1;
                motor_running = 1'b1;
            end

            M_SPIN_RUN: begin
                motor_spin    = 1'b1;
                motor_running = 1'b1;
            end

            default: begin
                // Motor stopped
            end
        endcase
    end

endmodule
