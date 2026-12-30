
`timescale 1ns/1ps

module i2c_nack_integration_tb;

    reg clk;
    reg rst_n;

    // APB interface
    reg PSEL;
    reg PENABLE;
    reg PWRITE;
    reg [7:0] PADDR;
    reg [31:0] PWDATA;

    wire [31:0] PRDATA;
    wire PREADY;
    wire PSLVERR;

    // I2C bus
    tri1 sda_bus;
    tri1 scl_bus;

    wire sda_drive_low;
    wire scl_drive_low;

    // Slave signals
    wire [7:0] received_data;
    wire start_detected;
    wire stop_detected;

    reg read_mode;
    reg [7:0] slave_data;

    // Clock generation
    initial begin
        clk = 0;
        forever #10 clk = ~clk;
    end

    // Open-drain connections
    assign sda_bus = sda_drive_low ? 1'b0 : 1'bz;
    assign scl_bus = scl_drive_low ? 1'b0 : 1'bz;

    // Master DUT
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

    // Slave configured to send NACK
    i2c_slave_model #(
        .SEND_ACK(1'b0)
    ) slave (
        .scl(scl_bus),
        .sda(sda_bus),

        .read_mode(read_mode),
        .slave_data(slave_data),

        .received_data(received_data),
        .start_detected(start_detected),
        .stop_detected(stop_detected)
    );

    // APB WRITE TASK
    task apb_write;
        input [7:0] address;
        input [31:0] data;

        begin
            @(negedge clk);

            PSEL = 1'b1;
            PENABLE = 1'b0;
            PWRITE = 1'b1;
            PADDR = address;
            PWDATA = data;

            @(negedge clk);

            PENABLE = 1'b1;

            wait(PREADY == 1'b1);

            @(negedge clk);

            PSEL = 1'b0;
            PENABLE = 1'b0;
            PWRITE = 1'b0;
        end
    endtask

    // Main test
    initial begin

        $dumpfile("i2c_nack_integration.vcd");
        $dumpvars(0, i2c_nack_integration_tb);

        rst_n = 0;

        PSEL = 0;
        PENABLE = 0;
        PWRITE = 0;
        PADDR = 0;
        PWDATA = 0;

        read_mode = 0;
        slave_data = 8'h00;

        $display("==================================");
        $display(" I2C MASTER-SLAVE NACK TEST");
        $display("==================================");

        #100;
        rst_n = 1;

        #100;

        // Write A5 into TXDATA
        $display("TEST: Writing A5 into TXDATA");
        apb_write(8'h08, 32'h000000A5);

        #100;

        // Start WRITE transaction
        $display("TEST: Starting NACK transaction");
        apb_write(8'h00, 32'h00000001);

        // Wait for STOP or timeout
        fork
            begin
                wait(stop_detected == 1'b1);

                #100;

                $display("");
                $display("==================================");
                $display(" NACK TEST RESULTS");
                $display("==================================");

                $display("Slave received : %h", received_data);
                $display("ACK error      : %b", dut.byte_ack_error);
                $display("STOP detected  : %b", stop_detected);

                if ((received_data === 8'hA5) &&
                    (dut.byte_ack_error === 1'b1) &&
                    (stop_detected === 1'b1)) begin

                    $display("");
                    $display("***** NACK TEST PASSED *****");

                end
                else begin

                    $display("");
                    $display("***** NACK TEST FAILED *****");

                end

                $display("==================================");

                $finish;
            end

            begin
                #300000;
                $display("ERROR: Simulation timeout!");
                $finish;
            end
        join_any

        disable fork;

    end

endmodule



