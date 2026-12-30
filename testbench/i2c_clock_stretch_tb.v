
`timescale 1ns/1ps

module i2c_clock_stretch_tb;

    reg clk;
    reg rst_n;

    reg PSEL;
    reg PENABLE;
    reg PWRITE;
    reg [7:0] PADDR;
    reg [31:0] PWDATA;

    wire [31:0] PRDATA;
    wire PREADY;
    wire PSLVERR;

    wire sda_drive_low;
    wire scl_drive_low;

    tri1 sda_bus;
    tri1 scl_bus;

    // Slave clock stretching control
    reg slave_scl_drive_low;
    reg stretch_started;
    reg stretch_released;

    wire [7:0] received_data;
    wire start_detected;
    wire stop_detected;

    reg read_mode;
    reg [7:0] slave_data;

    reg [7:0] expected_data;

    // Shared open-drain buses
    assign sda_bus = sda_drive_low ? 1'b0 : 1'bz;

    assign scl_bus =
        (scl_drive_low || slave_scl_drive_low) ? 1'b0 : 1'bz;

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

    // Slave model
    i2c_slave_model slave (
        .scl(scl_bus),
        .sda(sda_bus),

        .read_mode(read_mode),
        .slave_data(slave_data),

        .received_data(received_data),
        .start_detected(start_detected),
        .stop_detected(stop_detected)
    );

    // System clock: 50 MHz
    initial begin
        clk = 0;
        forever #10 clk = ~clk;
    end

    // APB write task
    task apb_write;
        input [7:0] address;
        input [31:0] data;
        begin
            @(negedge clk);
            PSEL = 1;
            PENABLE = 0;
            PWRITE = 1;
            PADDR = address;
            PWDATA = data;

            @(negedge clk);
            PENABLE = 1;

            @(posedge clk);
            @(negedge clk);

            PSEL = 0;
            PENABLE = 0;
            PWRITE = 0;
            PADDR = 0;
            PWDATA = 0;
        end
    endtask

// Slave clock stretching during WRITE_B
initial begin
    slave_scl_drive_low = 0;
    stretch_started = 0;
    stretch_released = 0;

    wait(rst_n == 1);

    // Wait until master enters WRITE_B
    wait(dut.bit_ctrl_inst.state == 4'd7);

    // Pull SCL LOW immediately when WRITE_B begins
    slave_scl_drive_low = 1;
    stretch_started = 1;

    $display("SLAVE: Starting clock stretch");

    // Hold SCL LOW for 2 microseconds
    #2000;

    // Release SCL
    slave_scl_drive_low = 0;
    stretch_released = 1;

    $display("SLAVE: Releasing SCL");
end

    // Main test
    initial begin
        rst_n = 0;

        PSEL = 0;
        PENABLE = 0;
        PWRITE = 0;
        PADDR = 0;
        PWDATA = 0;

        read_mode = 0;
        slave_data = 8'hA5;
        expected_data = 8'hA5;

        #100;
        rst_n = 1;

        $display("==================================");
        $display(" I2C CLOCK STRETCHING TEST");
        $display("==================================");

        // Load transmit data
        apb_write(8'h08, 32'h000000A5);

        #100;

        // Start I2C transaction
        apb_write(8'h00, 32'h00000001);

        fork
            begin
                wait(stop_detected == 1);

                #100;

                $display("");
                $display("Expected data : %h", expected_data);
                $display("Received data : %h", received_data);
                $display("Stretch started : %b", stretch_started);
                $display("Stretch released: %b", stretch_released);
                $display("ACK error       : %b", dut.byte_ack_error);

                if ((received_data === expected_data) &&
                    (stretch_started === 1'b1) &&
                    (stretch_released === 1'b1) &&
                    (dut.byte_ack_error === 1'b0)) begin

                    $display("***** CLOCK STRETCH TEST PASSED *****");
                end
                else begin
                    $display("***** CLOCK STRETCH TEST FAILED *****");
                end

                $finish;
            end

            begin
                #500000;
                $display("ERROR: Simulation timeout!");
                $finish;
            end
        join
    end

    // Debug: Monitor bit controller
always @(dut.bit_ctrl_inst.state) begin
    $display("TIME=%0t | STATE=%0d | TICK=%b | SCL_MASTER=%b | SCL_BUS=%b",
             $time,
             dut.bit_ctrl_inst.state,
             dut.tick,
             scl_drive_low,
             scl_bus);
end

always @(sda_bus or scl_bus) begin
    #1;
    $display("BUS TIME=%0t | SDA=%b | SCL=%b | STATE=%0d | SDA_MASTER=%b | SCL_MASTER=%b",
             $time,
             sda_bus,
             scl_bus,
             dut.bit_ctrl_inst.state,
             sda_drive_low,
             scl_drive_low);
end
    // Waveform
    initial begin
        $dumpfile("i2c_clock_stretch.vcd");
        $dumpvars(0, i2c_clock_stretch_tb);
    end

always @(posedge clk) begin
    $display(
        "BYTE TRACE: TIME=%0t | TOP_STATE=%0d | BYTE_STATE=%0d | BIT_COUNT=%0d | BIT_CMD=%b | BIT_VALID=%b | BIT_DONE=%b | BYTE_BUSY=%b | BYTE_DONE=%b | TX_BIT=%b",
        $time,
        dut.state,
        dut.byte_ctrl_inst.state,
        dut.byte_ctrl_inst.bit_count,
        dut.bit_cmd,
        dut.bit_cmd_valid,
        dut.bit_done,
        dut.byte_busy,
        dut.byte_done,
        dut.bit_tx_bit
    );
end

always @(posedge clk) begin
    if (dut.state == 3 || dut.state == 4 || dut.state == 5) begin
        $display(
            "FIFO CHECK: TIME=%0t | TOP_STATE=%0d | FIFO_EMPTY=%b | FIFO_DATA=%h | BYTE_DATA_IN=%h | BYTE_STATE=%0d",
            $time,
            dut.state,
            dut.tx_fifo_empty,
            dut.tx_fifo_data,
            dut.byte_data_in,
            dut.byte_ctrl_inst.state
        );
    end
end

always @(posedge clk) begin
    if (dut.bit_cmd_valid) begin
        $display(
            "BIT LAUNCH: TIME=%0t | CMD=%b | BIT_COUNT=%0d | SHIFT_REG=%b | TX_BIT=%b",
            $time,
            dut.bit_cmd,
            dut.byte_ctrl_inst.bit_count,
            dut.byte_ctrl_inst.shift_reg,
            dut.bit_tx_bit
        );
    end
end


endmodule

















