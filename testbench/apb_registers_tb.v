`timescale 1ns/1ps

module tb_apb_registers;

    reg PCLK;
    reg PRESETn;
    reg PSEL;
    reg PENABLE;
    reg PWRITE;
    reg [7:0] PADDR;
    reg [31:0] PWDATA;

    wire [31:0] PRDATA;
    wire PREADY;
    wire PSLVERR;

    reg busy;
    reg done;
    reg [7:0] rx_data;
    reg rx_valid;
    reg ack_error;

    wire [7:0] ctrl;
    wire [7:0] tx_data;
    wire tx_write;

    // Instantiate APB register module
    apb_registers DUT (
        .PCLK(PCLK),
        .PRESETn(PRESETn),
        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR),
        .busy(busy),
        .done(done),
        .ack_error(ack_error),
        .rx_data(rx_data),
        .rx_valid(rx_valid),
        .ctrl(ctrl),
        .tx_data(tx_data),
        .tx_write(tx_write)
    );

    // Clock generation
    initial begin
        PCLK = 0;
        forever #5 PCLK = ~PCLK;
    end

    // APB write task
    task apb_write;
        input [7:0] address;
        input [31:0] data;
        begin
            @(negedge PCLK);
            PSEL = 1;
            PENABLE = 0;
            PWRITE = 1;
            PADDR = address;
            PWDATA = data;

            @(negedge PCLK);
            PENABLE = 1;

            @(negedge PCLK);
            PSEL = 0;
            PENABLE = 0;
            PWRITE = 0;
        end
    endtask

    // APB read task
    task apb_read;
        input [7:0] address;
        begin
            @(negedge PCLK);
            PSEL = 1;
            PENABLE = 0;
            PWRITE = 0;
            PADDR = address;

            @(negedge PCLK);
            PENABLE = 1;

            #1;
            $display("READ: Address=%h Data=%h Error=%b",
                     PADDR, PRDATA, PSLVERR);

            @(negedge PCLK);
            PSEL = 0;
            PENABLE = 0;
        end
    endtask

    // Main test sequence
    initial begin

        $dumpfile("apb_registers.vcd");
        $dumpvars(0, tb_apb_registers);

        // Initial values
        PRESETn = 0;
        PSEL = 0;
        PENABLE = 0;
        PWRITE = 0;
        PADDR = 0;
        PWDATA = 0;

        busy = 0;
        done = 0;
        ack_error = 0;
        rx_data = 0;
        rx_valid = 0;

        // Reset
        #20;
        PRESETn = 1;

        // Test CTRL write
        apb_write(8'h00, 32'h00000005);
        $display("CTRL = %h", ctrl);

        // Test TXDATA write
        apb_write(8'h08, 32'h000000A5);
        $display("TX_DATA = %h", tx_data);

        // Test TXDATA read
        apb_read(8'h08);

        // Test STATUS read
        busy = 1;
        done = 0;
        ack_error=0;
        apb_read(8'h04);
        
        // Test STATUS with NACK
busy = 0;
done = 1;
ack_error = 1;
apb_read(8'h04);

        // Test RXDATA capture
        @(negedge PCLK);
        rx_data = 8'h3C;
        rx_valid = 1;

        @(negedge PCLK);
        rx_valid = 0;

        apb_read(8'h0C);

        // Test invalid address
        @(negedge PCLK);
        PSEL = 1;
        PENABLE = 0;
        PWRITE = 0;
        PADDR = 8'h10;

        @(negedge PCLK);
        PENABLE = 1;

        #1;
        $display("INVALID ADDRESS ERROR = %b", PSLVERR);

        @(negedge PCLK);
        PSEL = 0;
        PENABLE = 0;

        #20;
        $display("APB REGISTER TEST COMPLETED");

        $finish;

    end

endmodule

