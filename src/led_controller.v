`timescale 1ns / 1ps

module led_controller (
    input  wire [3:0] state,
    input  wire       paused, warning, cycle_done,
    output wire [7:0] led
);
    assign led[0] = 1'b1;
    assign led[1] = (state == 4'd3);
    assign led[2] = (state == 4'd4) || (state == 4'd10);
    assign led[3] = (state == 4'd6);
    assign led[4] = (state == 4'd5) || (state == 4'd7);
    assign led[5] = (state == 4'd8);
    assign led[6] = paused || warning;
    assign led[7] = cycle_done;
endmodule
