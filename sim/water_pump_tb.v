`timescale 1ns / 1ps

module water_pump_tb;

    reg        clk;
    reg        rst;
    reg        inlet_cmd;
    reg        drain_cmd;
    reg  [1:0] water_level;

    wire       valve_open;
    wire       pump_on;

    localparam [1:0] WL_EMPTY  = 2'b00;
    localparam [1:0] WL_LOW    = 2'b01;
    localparam [1:0] WL_NORMAL = 2'b10;
    localparam [1:0] WL_HIGH   = 2'b11;

    integer errors;

    water_controller u_water (
        .clk          (clk),
        .rst          (rst),
        .inlet_cmd    (inlet_cmd),
        .drain_active (drain_cmd),
        .water_level  (water_level),
        .valve_open   (valve_open)
    );

    pump_controller u_pump (
        .clk          (clk),
        .rst          (rst),
        .drain_cmd    (drain_cmd),
        .inlet_active (inlet_cmd),
        .pump_on      (pump_on)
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

    initial begin
        errors      = 0;
        rst         = 1'b1;
        inlet_cmd   = 1'b0;
        drain_cmd   = 1'b0;
        water_level = WL_EMPTY;

        repeat (2) @(negedge clk);
        rst = 1'b0;
        check_cond(!valve_open && !pump_on, "both off after reset");

        // FILL: inlet ON, pump OFF
        @(negedge clk);
        inlet_cmd   = 1'b1;
        drain_cmd   = 1'b0;
        water_level = WL_LOW;
        @(negedge clk);
        check_cond(valve_open && !pump_on, "FILL: valve ON, pump OFF");

        // Overflow safety: water_level HIGH closes valve
        @(negedge clk);
        water_level = WL_HIGH;
        @(negedge clk);
        check_cond(!valve_open && !pump_on, "HIGH water level closes inlet valve");

        // WASH: both OFF
        @(negedge clk);
        inlet_cmd   = 1'b0;
        drain_cmd   = 1'b0;
        water_level = WL_NORMAL;
        @(negedge clk);
        check_cond(!valve_open && !pump_on, "WASH: valve OFF, pump OFF");

        // DRAIN: inlet OFF, pump ON
        @(negedge clk);
        inlet_cmd   = 1'b0;
        drain_cmd   = 1'b1;
        water_level = WL_NORMAL;
        @(negedge clk);
        check_cond(!valve_open && pump_on, "DRAIN: valve OFF, pump ON");

        // Safety interlock: simultaneous inlet + drain keeps both OFF
        @(negedge clk);
        inlet_cmd   = 1'b1;
        drain_cmd   = 1'b1;
        water_level = WL_LOW;
        @(negedge clk);
        check_cond(!valve_open && !pump_on, "interlock blocks inlet and pump together");

        #20;
        if (errors == 0)
            $display("WATER AND PUMP TESTBENCH PASSED");
        else
            $display("WATER AND PUMP TESTBENCH FAILED WITH %0d ERROR(S)", errors);

        $finish;
    end

endmodule
