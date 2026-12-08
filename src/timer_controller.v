`timescale 1ns / 1ps

module timer_controller #(
    parameter CLK_FREQ = 100_000_000
) (
    input  wire       clk,
    input  wire       rst,
    input  wire       timer_load,
    input  wire       timer_en,
    input  wire [7:0] stage_time,
    output reg  [7:0] time_remaining,
    output reg        sec_tick,
    output reg        timer_done
);

    reg [26:0] clk_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            clk_cnt        <= 27'd0;
            time_remaining <= 8'd0;
            sec_tick       <= 1'b0;
            timer_done     <= 1'b0;
        end else if (timer_load) begin
            clk_cnt        <= 27'd0;
            time_remaining <= stage_time;
            sec_tick       <= 1'b0;
            timer_done     <= (stage_time == 8'd0) ? 1'b1 : 1'b0;
        end else if (timer_en && !timer_done) begin
            if (clk_cnt >= CLK_FREQ - 1) begin
                clk_cnt  <= 27'd0;
                sec_tick <= 1'b1;

                if (time_remaining <= 8'd1) begin
                    time_remaining <= 8'd0;
                    timer_done     <= 1'b1;
                end else begin
                    time_remaining <= time_remaining - 8'd1;
                end
            end else begin
                clk_cnt  <= clk_cnt + 27'd1;
                sec_tick <= 1'b0;
            end
        end else begin
            sec_tick <= 1'b0;
        end
    end

endmodule
