
`timescale 1ns/1ps

module i2c_slave_read_integration_tb;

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

    // Slave model signals
    reg read_mode;
    reg [7:0] slave_data;

    wire [7:0] received_data;
    wire start_detected;
    wire stop_detected;

    reg [31:0] master_received_data;

    // Clock generation: 50 MHz
    initial begin
        clk = 0;
        forever #10 clk = ~clk;
    end

    // Open-drain bus connections
    assign sda_bus = sda_drive_low ? 1'b0 : 1'bz;
    assign scl_bus = scl_drive_low ? 1'b0 : 1'bz;

    // I2C Master DUT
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

    // I2C Slave model
    i2c_slave_model slave (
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

            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b1;
            PADDR   = address;
            PWDATA  = data;

            @(negedge clk);

            PENABLE = 1'b1;

            wait(PREADY == 1'b1);

            @(negedge clk);

            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
        end
    endtask

    // APB READ TASK
    task apb_read;
        input [7:0] address;
        output [31:0] data;

        begin
            @(negedge clk);

            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = address;

            @(negedge clk);

            PENABLE = 1'b1;

            wait(PREADY == 1'b1);

            @(negedge clk);

            data = PRDATA;

            PSEL    = 1'b0;
            PENABLE = 1'b0;
        end
    endtask

    // Monitor START condition
    always @(posedge start_detected) begin
        $display("SLAVE: START detected");
    end

    // Monitor STOP condition
    always @(posedge stop_detected) begin
        $display("SLAVE: STOP detected");
    end

    // MAIN TEST
    initial begin

        $dumpfile("i2c_slave_read_integration.vcd");
        $dumpvars(0, i2c_slave_read_integration_tb);

        // Initial values
        rst_n = 0;

        PSEL = 0;
        PENABLE = 0;
        PWRITE = 0;
        PADDR = 0;
        PWDATA = 0;

        read_mode = 1'b1;
        slave_data = 8'h3C;

        master_received_data = 0;

        $display("==================================");
        $display(" I2C MASTER-SLAVE READ TEST");
        $display("==================================");

        // Reset
        #100;
        rst_n = 1;

        #100;

        $display("TEST: Slave data = %h", slave_data);
        $display("TEST: Starting I2C READ transaction");

        // CTRL address = 0x00
        // CTRL[0] = START
        // CTRL[1] = READ
        apb_write(8'h00, 32'h00000003);

        // Wait for slave to detect STOP
        fork
            begin
                wait(stop_detected == 1'b1);
            end

            begin
                #500000;
                $display("ERROR: Transaction timeout!");
                $finish;
            end
        join_any

        disable fork;

        // Allow RXDATA register to settle
        #100;

        // Read RXDATA register (address 0x0C)
        apb_read(8'h0C, master_received_data);

        $display("");
        $display("==================================");
        $display(" TRANSACTION RESULTS");
        $display("==================================");

        $display("Expected data : %h", slave_data);
        $display("Received data : %h", master_received_data[7:0]);
        $display("ACK error     : %b", dut.byte_ack_error);

        if (master_received_data[7:0] == slave_data &&
            dut.byte_ack_error == 1'b0) begin

            $display("");
            $display("***** READ TEST PASSED *****");

        end
        else begin

            $display("");
            $display("***** READ TEST FAILED *****");

        end

        $display("==================================");

        #100;
        $finish;

    end

endmodule


