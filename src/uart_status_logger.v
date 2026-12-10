`timescale 1ns / 1ps

// 115200-baud 8N1 UART live status logger for PuTTY (Nexys A7 UART_RXD_OUT = pin D4).
// Prints a formatted status line immediately on any state/timer/sensor/fault change,
// and every ~2 seconds as a heartbeat so PuTTY always displays live status on connect.
module uart_status_logger #(
    parameter integer CLK_FREQ         = 100_000_000,
    parameter integer BAUD_RATE        = 115_200,
    parameter integer HEARTBEAT_CYCLES = 200_000_000
) (
    input  wire       clk,
    input  wire       rst,
    input  wire [1:0] prog_sel,
    input  wire [3:0] state,
    input  wire [7:0] time_remaining,
    input  wire       remaining_valid,
    input  wire [1:0] water_level,
    input  wire [2:0] motor_state,
    input  wire [4:0] fault_flags,
    input  wire       active_fault,
    input  wire       door_open,
    input  wire       paused,
    output reg        uart_tx
);

    localparam integer CLKS_PER_BIT = (CLK_FREQ / BAUD_RATE > 1) ? (CLK_FREQ / BAUD_RATE) : 2;
    localparam integer LINE_LEN     = 78; // indices 0..77

    // Change-detection & 2-second heartbeat
    wire [28:0] live_sig = {prog_sel, state, time_remaining, remaining_valid,
                            water_level, motor_state, fault_flags,
                            active_fault, door_open, paused};
    reg  [28:0] prev_sig;
    reg  [27:0] hb_cnt;
    reg         send_pending;

    // Captured atomic snapshot for the line currently being transmitted
    reg  [1:0] s_prog;
    reg  [3:0] s_state;
    reg  [7:0] s_time;
    reg        s_valid;
    reg  [1:0] s_water;
    reg  [2:0] s_motor;
    reg  [4:0] s_fflags;
    reg        s_fault;
    reg        s_door;
    reg        s_paused;

    // UART TX serializer state
    localparam [1:0] TX_IDLE  = 2'd0;
    localparam [1:0] TX_LOAD  = 2'd1;
    localparam [1:0] TX_SHIFT = 2'd2;

    reg  [1:0] tx_state;
    reg  [6:0] char_idx;
    reg  [3:0] bit_idx;
    reg [15:0] baud_cnt;
    reg  [9:0] shift_reg;

    wire [7:0] clamped_sec = (s_time > 8'd99) ? 8'd99 : s_time;
    wire [7:0] tens_ascii  = 8'h30 + (clamped_sec / 8'd10);
    wire [7:0] ones_ascii  = 8'h30 + (clamped_sec % 8'd10);

    reg  [7:0] cur_char;
    reg [47:0] prog_str;   // 6 chars
    reg [63:0] state_str;  // 8 chars
    reg [47:0] water_str;  // 6 chars
    reg [31:0] motor_str;  // 4 chars
    reg [79:0] status_str; // 10 chars

    always @(*) begin
        case (s_prog)
            2'd0:    prog_str = "QUICK ";
            2'd1:    prog_str = "NORMAL";
            2'd2:    prog_str = "HEAVY ";
            default: prog_str = "SPIN  ";
        endcase

        case (s_state)
            4'd0:    state_str = "IDLE    ";
            4'd1:    state_str = "SELECT  ";
            4'd2:    state_str = "DOOR_CHK";
            4'd3:    state_str = "FILL    ";
            4'd4:    state_str = "WASH    ";
            4'd5:    state_str = "DRAIN_1 ";
            4'd6:    state_str = "RINSE   ";
            4'd7:    state_str = "DRAIN_2 ";
            4'd8:    state_str = "SPIN    ";
            4'd9:    state_str = "COMPLETE";
            4'd10:   state_str = "PRE_SOAK";
            default: state_str = "IDLE    ";
        endcase

        case (s_water)
            2'd0:    water_str = "EMPTY ";
            2'd1:    water_str = "LOW   ";
            2'd2:    water_str = "NORMAL";
            default: water_str = "FULL  ";
        endcase

        case (s_motor)
            3'd1, 3'd5: motor_str = "CW  ";
            3'd3:       motor_str = "CCW ";
            3'd6:       motor_str = "SPIN";
            default:    motor_str = "OFF ";
        endcase

        if (s_fault && s_fflags[3])
            status_str = "FAULT:HOT ";
        else if (s_door)
            status_str = "DOOR_OPEN ";
        else if (s_fault && s_fflags[1])
            status_str = "FAULT:FILL";
        else if (s_fault && s_fflags[2])
            status_str = "FAULT:DRN ";
        else if (s_fault && s_fflags[4])
            status_str = "FAULT:SPIN";
        else if (s_paused && s_valid)
            status_str = "PAUSED    ";
        else if (s_state == 4'd9)
            status_str = "DONE      ";
        else
            status_str = "OK        ";
    end

    // Format: "[P1 QUICK ] STATE: FILL     TIME: 06s WATER: LOW    MOTOR: OFF  | OK        \r\n"
    always @(*) begin
        case (char_idx)
            7'd0:  cur_char = "[";
            7'd1:  cur_char = "P";
            7'd2:  cur_char = 8'h31 + {6'd0, s_prog};
            7'd3:  cur_char = " ";
            7'd4:  cur_char = prog_str[47:40];
            7'd5:  cur_char = prog_str[39:32];
            7'd6:  cur_char = prog_str[31:24];
            7'd7:  cur_char = prog_str[23:16];
            7'd8:  cur_char = prog_str[15:8];
            7'd9:  cur_char = prog_str[7:0];
            7'd10: cur_char = "]";
            7'd11: cur_char = " ";
            7'd12: cur_char = "S";
            7'd13: cur_char = "T";
            7'd14: cur_char = "A";
            7'd15: cur_char = "T";
            7'd16: cur_char = "E";
            7'd17: cur_char = ":";
            7'd18: cur_char = " ";
            7'd19: cur_char = state_str[63:56];
            7'd20: cur_char = state_str[55:48];
            7'd21: cur_char = state_str[47:40];
            7'd22: cur_char = state_str[39:32];
            7'd23: cur_char = state_str[31:24];
            7'd24: cur_char = state_str[23:16];
            7'd25: cur_char = state_str[15:8];
            7'd26: cur_char = state_str[7:0];
            7'd27: cur_char = " ";
            7'd28: cur_char = "T";
            7'd29: cur_char = "I";
            7'd30: cur_char = "M";
            7'd31: cur_char = "E";
            7'd32: cur_char = ":";
            7'd33: cur_char = " ";
            7'd34: cur_char = s_valid ? tens_ascii : "-";
            7'd35: cur_char = s_valid ? ones_ascii : "-";
            7'd36: cur_char = "s";
            7'd37: cur_char = " ";
            7'd38: cur_char = "W";
            7'd39: cur_char = "A";
            7'd40: cur_char = "T";
            7'd41: cur_char = "E";
            7'd42: cur_char = "R";
            7'd43: cur_char = ":";
            7'd44: cur_char = " ";
            7'd45: cur_char = water_str[47:40];
            7'd46: cur_char = water_str[39:32];
            7'd47: cur_char = water_str[31:24];
            7'd48: cur_char = water_str[23:16];
            7'd49: cur_char = water_str[15:8];
            7'd50: cur_char = water_str[7:0];
            7'd51: cur_char = " ";
            7'd52: cur_char = "M";
            7'd53: cur_char = "O";
            7'd54: cur_char = "T";
            7'd55: cur_char = "O";
            7'd56: cur_char = "R";
            7'd57: cur_char = ":";
            7'd58: cur_char = " ";
            7'd59: cur_char = motor_str[31:24];
            7'd60: cur_char = motor_str[23:16];
            7'd61: cur_char = motor_str[15:8];
            7'd62: cur_char = motor_str[7:0];
            7'd63: cur_char = " ";
            7'd64: cur_char = "|";
            7'd65: cur_char = " ";
            7'd66: cur_char = status_str[79:72];
            7'd67: cur_char = status_str[71:64];
            7'd68: cur_char = status_str[63:56];
            7'd69: cur_char = status_str[55:48];
            7'd70: cur_char = status_str[47:40];
            7'd71: cur_char = status_str[39:32];
            7'd72: cur_char = status_str[31:24];
            7'd73: cur_char = status_str[23:16];
            7'd74: cur_char = status_str[15:8];
            7'd75: cur_char = status_str[7:0];
            7'd76: cur_char = 8'h0D; // CR
            7'd77: cur_char = 8'h0A; // LF
            default: cur_char = 8'h20;
        endcase
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            uart_tx      <= 1'b1;
            tx_state     <= TX_IDLE;
            send_pending <= 1'b1; // Send initial status right after reset
            prev_sig     <= 29'd0;
            hb_cnt       <= 28'd0;
            char_idx     <= 7'd0;
            bit_idx      <= 4'd0;
            baud_cnt     <= 16'd0;
            shift_reg    <= 10'h3FF;
            s_prog       <= 2'd1;
            s_state      <= 4'd0;
            s_time       <= 8'd0;
            s_valid      <= 1'b0;
            s_water      <= 2'd0;
            s_motor      <= 3'd0;
            s_fflags     <= 5'd0;
            s_fault      <= 1'b0;
            s_door       <= 1'b0;
            s_paused     <= 1'b0;
        end else begin
            // Detect any status change or 2-second heartbeat
            if (live_sig != prev_sig) begin
                prev_sig     <= live_sig;
                send_pending <= 1'b1;
                hb_cnt       <= 28'd0;
            end else if (hb_cnt >= HEARTBEAT_CYCLES - 1) begin
                hb_cnt       <= 28'd0;
                send_pending <= 1'b1;
            end else begin
                hb_cnt <= hb_cnt + 28'd1;
            end

            case (tx_state)
                TX_IDLE: begin
                    uart_tx <= 1'b1;
                    if (send_pending) begin
                        send_pending <= 1'b0;
                        s_prog       <= prog_sel;
                        s_state      <= state;
                        s_time       <= time_remaining;
                        s_valid      <= remaining_valid;
                        s_water      <= water_level;
                        s_motor      <= motor_state;
                        s_fflags     <= fault_flags;
                        s_fault      <= active_fault;
                        s_door       <= door_open;
                        s_paused     <= paused;
                        char_idx     <= 7'd0;
                        tx_state     <= TX_LOAD;
                    end
                end

                TX_LOAD: begin
                    uart_tx   <= 1'b1;
                    shift_reg <= {1'b1, cur_char, 1'b0}; // Stop(1), Data[7:0], Start(0)
                    bit_idx   <= 4'd0;
                    baud_cnt  <= 16'd0;
                    tx_state  <= TX_SHIFT;
                end

                TX_SHIFT: begin
                    uart_tx <= shift_reg[0];
                    if (baud_cnt >= CLKS_PER_BIT - 1) begin
                        baud_cnt <= 16'd0;
                        if (bit_idx == 4'd9) begin
                            if (char_idx == LINE_LEN - 1) begin
                                tx_state <= TX_IDLE;
                            end else begin
                                char_idx <= char_idx + 7'd1;
                                tx_state <= TX_LOAD;
                            end
                        end else begin
                            bit_idx   <= bit_idx + 4'd1;
                            shift_reg <= {1'b1, shift_reg[9:1]};
                        end
                    end else begin
                        baud_cnt <= baud_cnt + 16'd1;
                    end
                end

                default: begin
                    tx_state <= TX_IDLE;
                    uart_tx  <= 1'b1;
                end
            endcase
        end
    end

endmodule
