
`timescale 1ns/1ps

module clock_divider_tb;

    // Testbench signals
    reg clk;
    reg rst_n;

    wire scl_clk;

    // Instantiate clock divider
    clock_divider #(
        .CLK_FREQ_HZ(50000000),
        .I2C_FREQ_HZ(100000)
    ) DUT (
        .clk(clk),
        .rst_n(rst_n),
        .scl_clk(scl_clk)
    );

    // Generate input clock
    initial begin
        clk = 0;
        forever #10 clk = ~clk;
    end

    // Apply reset and run simulation
    initial begin

        rst_n = 0;

        #25;
        rst_n = 1;

        #12000;

        $finish;

    end

    // Monitor output
    initial begin
        $monitor("Time=%0t | Reset=%b | SCL=%b",
                  $time, rst_n, scl_clk);
    end

    // Generate waveform file
    initial begin
        $dumpfile("clock_divider.vcd");
        $dumpvars(0, clock_divider_tb);
    end

endmodule

