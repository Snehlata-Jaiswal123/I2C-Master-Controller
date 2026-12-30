
`timescale 1ns/1ps

module i2c_reset_tb;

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

    // I2C signals
    wire sda_drive_low;
    wire scl_drive_low;

    tri1 sda_bus;
    tri1 scl_bus;

    assign sda_bus = sda_drive_low ? 1'b0 : 1'bz;
    assign scl_bus = scl_drive_low ? 1'b0 : 1'bz;

    // DUT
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

    // Clock: 10 ns period
    always #5 clk = ~clk;

    // APB write task
    task apb_write;
        input [7:0] address;
        input [31:0] data;
        begin
            @(negedge clk);
            PSEL = 1'b1;
            PENABLE = 1'b1;
            PWRITE = 1'b1;
            PADDR = address;
            PWDATA = data;

            @(negedge clk);
            PSEL = 1'b0;
            PENABLE = 1'b0;
            PWRITE = 1'b0;
            PADDR = 8'h00;
            PWDATA = 32'h00000000;
        end
    endtask

    integer timeout_count;

    initial begin

        $display("----------------------------------");
        $display("       I2C RESET VERIFICATION");
        $display("----------------------------------");

        // Initial values
        clk = 0;
        rst_n = 0;

        PSEL = 0;
        PENABLE = 0;
        PWRITE = 0;
        PADDR = 0;
        PWDATA = 0;

        // Apply initial reset
        repeat (5) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        repeat (3) @(posedge clk);

        // Write data into TX FIFO
$display("TEST: Writing data A5 into TXDATA");
apb_write(8'h08, 32'h000000A5);

// Allow FIFO to sample tx_write
repeat (2) @(posedge clk);
#1;

if (dut.tx_fifo_empty !== 1'b0) begin
    $display("ERROR: TX FIFO did not receive data");
    $display("tx_write = %b", dut.tx_write);
    $display("FIFO count = %d", dut.tx_fifo_inst.count);
    $fatal;
end

$display("TX FIFO contains data.");

        $display("TX FIFO contains data.");

        // Start I2C write transaction
        $display("TEST: Starting I2C transaction");
        apb_write(8'h00, 32'h00000001);

        // Wait until top-level FSM enters START state
        timeout_count = 0;

        while (dut.state !== 3'b001 && timeout_count < 100) begin
            @(posedge clk);
            timeout_count = timeout_count + 1;
        end

        if (dut.state !== 3'b001) begin
            $display("ERROR: FSM did not enter START state");
            $fatal;
        end

        $display("FSM entered START state.");

        // Assert reset during active transaction
        $display("TEST: Asserting reset during transaction");

        @(negedge clk);
        rst_n = 0;

        repeat (3) @(posedge clk);
        #1;

        // Check FSM reset
        if (dut.state !== 3'b000) begin
            $display("ERROR: FSM did not return to IDLE");
            $fatal;
        end

        // Check APB registers
        if (dut.ctrl !== 8'h00) begin
            $display("ERROR: CTRL register not reset");
            $fatal;
        end

        if (dut.tx_data !== 8'h00) begin
            $display("ERROR: TXDATA register not reset");
            $fatal;
        end

        if (dut.apb_inst.rx_data_reg !== 8'h00) begin
            $display("ERROR: RXDATA register not reset");
            $fatal;
        end

        // Check transaction control registers
        if (dut.start_previous !== 1'b0 ||
            dut.transaction_rw !== 1'b0 ||
            dut.transaction_nack !== 1'b0) begin
            $display("ERROR: Transaction control signals not reset");
            $fatal;
        end

        // Check FIFO
        if (dut.tx_fifo_empty !== 1'b1) begin
            $display("ERROR: TX FIFO did not become empty");
            $fatal;
        end

        // Check controllers
        if (dut.byte_busy !== 1'b0) begin
            $display("ERROR: Byte controller still busy");
            $fatal;
        end

        if (dut.bit_busy !== 1'b0) begin
            $display("ERROR: Bit controller still busy");
            $fatal;
        end

        // Check open-drain bus release
        if (sda_bus !== 1'b1 || scl_bus !== 1'b1) begin
            $display("ERROR: SDA or SCL not released after reset");
            $fatal;
        end

        $display("----------------------------------");
        $display("FSM state       : IDLE");
        $display("CTRL register   : %h", dut.ctrl);
        $display("TXDATA register : %h", dut.tx_data);
        $display("TX FIFO empty   : %b", dut.tx_fifo_empty);
        $display("Byte busy       : %b", dut.byte_busy);
        $display("Bit busy        : %b", dut.bit_busy);
        $display("SDA bus         : %b", sda_bus);
        $display("SCL bus         : %b", scl_bus);
        $display("----------------------------------");
        $display("***** RESET TEST PASSED *****");
        $display("----------------------------------");

        $finish;
    end

endmodule


