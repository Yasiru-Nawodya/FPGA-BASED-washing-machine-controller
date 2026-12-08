`timescale 1ns / 1ps

module input_controller #(
    parameter integer DEBOUNCE_CYCLES = 1_000_000
) (
    input  wire clk,
    input  wire btnc, btnu, btnd, btnl, btnr,
    output wire rst, start_pause, prog_up, prog_down, prog_confirm
);
    wire start_press, up_press, down_press, confirm_press;

    debounce #(.STABLE_CYCLES(DEBOUNCE_CYCLES)) reset_button
        (.clk(clk), .button(btnl), .level(rst), .pressed());
    debounce #(.STABLE_CYCLES(DEBOUNCE_CYCLES)) start_button
        (.clk(clk), .button(btnc), .level(), .pressed(start_press));
    debounce #(.STABLE_CYCLES(DEBOUNCE_CYCLES)) up_button
        (.clk(clk), .button(btnu), .level(), .pressed(up_press));
    debounce #(.STABLE_CYCLES(DEBOUNCE_CYCLES)) down_button
        (.clk(clk), .button(btnd), .level(), .pressed(down_press));
    debounce #(.STABLE_CYCLES(DEBOUNCE_CYCLES)) confirm_button
        (.clk(clk), .button(btnr), .level(), .pressed(confirm_press));

    assign start_pause = start_press && !rst;
    assign prog_up = up_press && !rst;
    assign prog_down = down_press && !rst;
    assign prog_confirm = confirm_press && !rst;
endmodule
