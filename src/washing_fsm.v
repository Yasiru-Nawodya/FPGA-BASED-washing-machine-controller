`timescale 1ns / 1ps

module washing_fsm (
    input  wire       clk,
    input  wire       rst,
    input  wire       start_pause,
    input  wire       prog_select_req,
    input  wire       prog_confirm,
    input  wire       door_closed,
    input  wire [1:0] water_level,
    input  wire       timer_done,
    input  wire       spin_only,
    input  wire       soak_en,
    input  wire       extra_rinse_en,
    input  wire [7:0] fill_time,
    input  wire [7:0] wash_time,
    input  wire [7:0] drain_time,
    input  wire [7:0] rinse_time,
    input  wire [7:0] spin_time,
    output reg  [3:0] state,
    output reg        paused,
    output reg        timer_load,
    output reg        timer_en,
    output reg  [7:0] stage_time,
    output reg        water_inlet,
    output reg        drain_pump,
    output reg  [1:0] motor_mode,
    output reg        cycle_done,
    output reg        prog_sel_en
);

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
    localparam [3:0] S_SOAK           = 4'd10;

    localparam [7:0] SOAK_TIME        = 8'd8;

    localparam [1:0] WL_EMPTY  = 2'b00;
    localparam [1:0] WL_NORMAL = 2'b10;

    localparam [1:0] MOTOR_OFF  = 2'b00;
    localparam [1:0] MOTOR_WASH = 2'b01;
    localparam [1:0] MOTOR_SPIN = 2'b10;

    reg [3:0] next_state;
    reg       extra_rinse_done;

    wire in_timed_state;
    wire next_is_timed;

    assign in_timed_state = (state == S_FILL)    ||
                            (state == S_SOAK)    ||
                            (state == S_WASH)    ||
                            (state == S_DRAIN_1) ||
                            (state == S_RINSE)   ||
                            (state == S_DRAIN_2) ||
                            (state == S_SPIN);

    assign next_is_timed  = (next_state == S_FILL)    ||
                            (next_state == S_SOAK)    ||
                            (next_state == S_WASH)    ||
                            (next_state == S_DRAIN_1) ||
                            (next_state == S_RINSE)   ||
                            (next_state == S_DRAIN_2) ||
                            (next_state == S_SPIN);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state            <= S_IDLE;
            paused           <= 1'b0;
            timer_load       <= 1'b0;
            extra_rinse_done <= 1'b0;
        end else begin
            state      <= next_state;
            timer_load <= (next_state != state) && next_is_timed;

            if (state == S_IDLE || state == S_DOOR_CHECK) begin
                extra_rinse_done <= 1'b0;
            end else if (state == S_DRAIN_2 && next_state == S_RINSE) begin
                extra_rinse_done <= 1'b1;
            end

            if (in_timed_state && next_is_timed) begin
                if (start_pause)
                    paused <= ~paused;
            end else begin
                paused <= 1'b0;
            end
        end
    end

    always @(*) begin
        next_state = state;

        case (state)
            S_IDLE: begin
                if (prog_select_req)
                    next_state = S_PROGRAM_SELECT;
                else if (start_pause || prog_confirm)
                    next_state = S_DOOR_CHECK;
            end

            S_PROGRAM_SELECT: begin
                if (prog_confirm || start_pause)
                    next_state = S_DOOR_CHECK;
            end

            S_DOOR_CHECK: begin
                if (door_closed) begin
                    if (spin_only)
                        next_state = S_SPIN;
                    else
                        next_state = S_FILL;
                end
            end

            S_FILL: begin
                if (!paused && !timer_load && timer_done && (water_level >= WL_NORMAL)) begin
                    if (soak_en)
                        next_state = S_SOAK;
                    else
                        next_state = S_WASH;
                end
            end

            S_SOAK: begin
                if (!paused && !timer_load && timer_done)
                    next_state = S_WASH;
            end

            S_WASH: begin
                if (!paused && !timer_load && timer_done)
                    next_state = S_DRAIN_1;
            end

            S_DRAIN_1: begin
                if (!paused && !timer_load && timer_done && (water_level == WL_EMPTY))
                    next_state = S_RINSE;
            end

            S_RINSE: begin
                if (!paused && !timer_load && timer_done)
                    next_state = S_DRAIN_2;
            end

            S_DRAIN_2: begin
                if (!paused && !timer_load && timer_done && (water_level == WL_EMPTY)) begin
                    if (extra_rinse_en && !extra_rinse_done)
                        next_state = S_RINSE;
                    else
                        next_state = S_SPIN;
                end
            end

            S_SPIN: begin
                if (!paused && !timer_load && timer_done)
                    next_state = S_COMPLETE;
            end

            S_COMPLETE: begin
                if (start_pause || prog_confirm)
                    next_state = S_IDLE;
            end

            default: begin
                next_state = S_IDLE;
            end
        endcase
    end

    always @(*) begin
        timer_en    = 1'b0;
        stage_time  = 8'd0;
        water_inlet = 1'b0;
        drain_pump  = 1'b0;
        motor_mode  = MOTOR_OFF;
        cycle_done  = 1'b0;
        prog_sel_en = 1'b0;

        case (state)
            S_IDLE,
            S_PROGRAM_SELECT: begin
                prog_sel_en = 1'b1;
            end

            S_DOOR_CHECK: begin
                // Hold outputs off until door is closed
            end

            S_FILL: begin
                stage_time = fill_time;
                if (!paused) begin
                    timer_en    = !timer_load;
                    water_inlet = 1'b1;
                end
            end

            S_SOAK: begin
                stage_time = SOAK_TIME;
                if (!paused) begin
                    timer_en   = !timer_load;
                    motor_mode = MOTOR_WASH;
                end
            end

            S_WASH: begin
                stage_time = wash_time;
                if (!paused) begin
                    timer_en   = !timer_load;
                    motor_mode = MOTOR_WASH;
                end
            end

            S_DRAIN_1,
            S_DRAIN_2: begin
                stage_time = drain_time;
                if (!paused) begin
                    timer_en   = !timer_load;
                    drain_pump = 1'b1;
                end
            end

            S_RINSE: begin
                stage_time = rinse_time;
                if (!paused) begin
                    timer_en    = !timer_load;
                    water_inlet = 1'b1;
                    motor_mode  = MOTOR_WASH;
                end
            end

            S_SPIN: begin
                stage_time = spin_time;
                if (!paused) begin
                    timer_en   = !timer_load;
                    motor_mode = MOTOR_SPIN;
                end
            end

            S_COMPLETE: begin
                cycle_done = 1'b1;
            end

            default: begin
                // Keep defaults
            end
        endcase
    end

endmodule
