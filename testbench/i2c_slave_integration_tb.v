
`timescale 1ns/1ps

module i2c_slave_integration_tb;

    // System signals
    reg clk;
    reg rst_n;

    // APB signals
    reg PSEL;
    reg PENABLE;
    reg PWRITE;
    reg [7:0] PADDR;
    reg [31:0] PWDATA;

    wire [31:0] PRDATA;
    wire PREADY;
    wire PSLVERR;

    // I2C master signals
    wire sda_drive_low;
    wire scl_drive_low;

    // Shared open-drain buses
    tri1 sda_bus;
    tri1 scl_bus;

    // Slave signals
    wire [7:0] received_data;
    wire start_detected;
    wire stop_detected;

    reg read_mode;
    reg [7:0] slave_data;

    // Expected data
    reg [7:0] expected_data;

    // Master SDA and SCL connections
    assign sda_bus = sda_drive_low ? 1'b0 : 1'bz;
    assign scl_bus = scl_drive_low ? 1'b0 : 1'bz;

    // --------------------------------
    // I2C Master DUT
    // --------------------------------

    i2c_apb_top dut (
        .clk(clk),
        .rst_n(rst_n),

        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PADDR(PADDR),
        .PWDATA(PWDATA),

        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR),

        .sda_in(sda_bus),
        .scl_in(scl_bus),
        .sda_drive_low(sda_drive_low),
        .scl_drive_low(scl_drive_low)
    );

    // --------------------------------
    // I2C Slave Model
    // --------------------------------

    i2c_slave_model slave (
        .scl(scl_bus),
        .sda(sda_bus),

        .read_mode(read_mode),
        .slave_data(slave_data),

        .received_data(received_data),
        .start_detected(start_detected),
        .stop_detected(stop_detected)
    );

    // --------------------------------
    // 50 MHz system clock
    // --------------------------------

    initial begin
        clk = 1'b0;
        forever #10 clk = ~clk;
    end

    // --------------------------------
    // APB WRITE TASK
    // --------------------------------

    task apb_write;
        input [7:0] address;
        input [31:0] data;

        begin
            // Setup phase
            @(negedge clk);
            PSEL = 1'b1;
            PENABLE = 1'b0;
            PWRITE = 1'b1;
            PADDR = address;
            PWDATA = data;

            // Access phase
            @(negedge clk);
            PENABLE = 1'b1;

            // Complete access
            @(posedge clk);
            @(negedge clk);

            PSEL = 1'b0;
            PENABLE = 1'b0;
            PWRITE = 1'b0;
            PADDR = 8'h00;
            PWDATA = 32'h00000000;
        end
    endtask

    // --------------------------------
    // Main Test
    // --------------------------------

    initial begin

        // Initialise signals
        rst_n = 1'b0;

        PSEL = 1'b0;
        PENABLE = 1'b0;
        PWRITE = 1'b0;

        PADDR = 8'h00;
        PWDATA = 32'h00000000;

        read_mode = 1'b0;
        slave_data = 8'hA5;
        expected_data = 8'hA5;

        // Apply reset
        #100;
        rst_n = 1'b1;

        $display("");
        $display("==================================");
        $display(" I2C MASTER-SLAVE WRITE TEST");
        $display("==================================");

        // Write A5 into TX FIFO
        $display("TEST: Writing A5 into TXDATA");
        apb_write(8'h08, 32'h000000A5);

        #100;

        // Start I2C transaction
        $display("TEST: Starting I2C transaction");
        apb_write(8'h00, 32'h00000001);

        // Wait for STOP or timeout
        fork

            begin
                wait(stop_detected == 1'b1);

                #100;

                $display("");
                $display("==================================");
                $display(" TRANSACTION RESULTS");
                $display("==================================");

                $display("Expected data : %h", expected_data);
                $display("Received data : %h", received_data);
                $display("START detected: %b", start_detected);
                $display("STOP detected : %b", stop_detected);
                $display("ACK error     : %b", dut.byte_ack_error);

                if ((received_data === expected_data) &&
                    (dut.byte_ack_error === 1'b0) &&
                    (stop_detected === 1'b1)) begin

                    $display("");
                    $display("***** TEST PASSED *****");

                end
                else begin

                    $display("");
                    $display("***** TEST FAILED *****");

                end

                $display("==================================");

                $finish;
            end

            begin
                #300000;

                $display("");
                $display("ERROR: Simulation timeout!");
                $display("Received data = %h", received_data);

                $finish;
            end

        join

    end

    // --------------------------------
    // Waveform Generation
    // --------------------------------

    initial begin
        $dumpfile("i2c_slave_integration.vcd");
        $dumpvars(0, i2c_slave_integration_tb);
    end

endmodule


