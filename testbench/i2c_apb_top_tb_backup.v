`timescale 1ns/1ps

module i2c_apb_top_tb;

    // Clock and Reset
    reg clk;
    reg rst_n;

    // APB Interface
    reg PSEL;
    reg PENABLE;
    reg PWRITE;
    reg [7:0] PADDR;
    reg [31:0] PWDATA;

    wire [31:0] PRDATA;
    wire PREADY;
    wire PSLVERR;

    // I2C Bus
    reg sda_in;
    wire sda_drive_low;
    wire scl_drive_low;
    reg [31:0] read_data;
    reg ack_read_pending;
    reg [7:0] slave_data;
    integer read_bit_index;

        // Instantiate the I2C APB Top Module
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

        .sda_in(sda_in),
        .sda_drive_low(sda_drive_low),
        .scl_drive_low(scl_drive_low)
    );

        // Clock Generation: 50 MHz
    initial begin
        clk = 0;
        forever #10 clk = ~clk;
    end

        // Reset Sequence
    initial begin
        rst_n = 0;

        PSEL = 0;
        PENABLE = 0;
        PWRITE = 0;
        PADDR = 0;
        PWDATA = 0;

        sda_in = 1;
        slave_data = 8'hA5;
read_bit_index = 0;

        #100;
        rst_n = 1;
    end

        // APB Write Task
    task apb_write;
        input [7:0] addr;
        input [31:0] data;

        begin
            // APB Setup Phase
            @(negedge clk);
            PSEL   = 1;
            PENABLE = 0;
            PWRITE = 1;
            PADDR  = addr;
            PWDATA = data;

            // APB Access Phase
            @(negedge clk);
            PENABLE = 1;

            // Complete Transaction
            @(negedge clk);
            PSEL   = 0;
            PENABLE = 0;
            PWRITE = 0;
        end
    endtask

        // APB Read Task
    task apb_read;
        input [7:0] addr;
        output reg [31:0] data;

        begin
            // APB Setup Phase
            @(negedge clk);
            PSEL = 1;
            PENABLE = 0;
            PWRITE = 0;
            PADDR = addr;
            PWDATA = 0;

            // APB Access Phase
            @(negedge clk);
            PENABLE = 1;

            // Capture Read Data
            #1;
            data = PRDATA;

            // Complete Transaction
            @(negedge clk);
            PSEL = 0;
            PENABLE = 0;
        end
    endtask

        // Main Test Sequence
    initial begin

        // Wait for reset to complete
        wait(rst_n == 1);
        #100;

        $display("--------------------------------");
        $display("Starting I2C APB Integration Test");
        $display("--------------------------------");

        // Step 1: Write data into TX FIFO
        $display("Writing data A5 into TXDATA...");
        apb_write(8'h08, 32'h000000A5);

        // Step 2: Give SDA a LOW ACK response
        sda_in = 1;

        // Step 3: Start I2C write transaction
        $display("Starting I2C transaction...");
        apb_write(8'h00, 32'h00000001);

        // Wait for transaction to finish
        #400000;

$display("Top FSM State = %b", dut.state);
$display("Byte Controller Busy = %b", dut.byte_busy);
$display("Byte Controller Done = %b", dut.byte_done);
$display("Bit Controller Busy = %b", dut.bit_busy);
$display("Bit Controller Done = %b", dut.bit_done);
$display("Tick = %b", dut.tick);


        // Step 4: Read STATUS register
        apb_read(8'h04, read_data);

        $display("STATUS register = %h", read_data);

        $display("--------------------------------");
        $display("Integration Test Finished");
        $display("--------------------------------");

        #100;
        $finish;
    end

        // Monitor Top-Level FSM
    always @(dut.state) begin
        $display("Time = %0t | Top FSM State = %b",
                 $time, dut.state);
    end


    // Monitor Start Request
    always @(dut.start_request) begin
        $display("Time=%0t | Start Request=%b | CTRL=%b | Previous=%b",
                 $time,
                 dut.start_request,
                 dut.ctrl,
                 dut.start_previous);
    end

    // Monitor FSM State Changes
    always @(dut.state) begin
        $display("Time=%0t | FSM State Changed to %b",
                 $time, dut.state);
    end  

       // Data Path Debug Information
    initial begin
        
        $dumpfile("i2c_integration.vcd");
        $dumpvars(0, i2c_apb_top_tb);
        // Wait for reset to complete
    wait(rst_n == 1);
    #100;

        $display("TX FIFO Data = %h", dut.tx_fifo_data);
        $display("Byte Data In = %h", dut.byte_data_in);
        $display("Bit Command = %b", dut.bit_cmd);
$display("Bit TX Data = %b", dut.bit_tx_bit);
$display("Bit Command Valid = %b", dut.bit_cmd_valid);
$display("Selected Command = %b", dut.selected_cmd);
$display("Selected Command Valid = %b", dut.selected_cmd_valid);
        $display("Byte Data Out = %h", dut.byte_data_out);
        $display("ACK Error = %b", dut.byte_ack_error);
    end
always @(posedge clk) begin
    if (dut.selected_cmd_valid) begin
        $display("Time=%0t | Command=%b | TX Bit=%b",
                 $time,
                 dut.selected_cmd,
                 dut.selected_tx_bit);
    end
end

always @(negedge clk) begin
    if (dut.bit_ctrl_inst.state == 4'd9) begin
        sda_in = 1'b1; // NACK: slave does not acknowledge
    end
    else if (dut.bit_ctrl_inst.state == 4'd10) begin
        sda_in = 1'b1; // Release SDA
    end
end

always @(posedge clk) begin
    if (dut.bit_ctrl_inst.state == 4'd10 &&
        dut.bit_ctrl_inst.rx_bit == 1'b0) begin

        $display("ACK CHECK: Master captured LOW (ACK received)");
    end
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        ack_read_pending <= 1'b0;
    end
    else begin

        if (dut.selected_cmd_valid &&
            dut.selected_cmd == 2'b11) begin

            ack_read_pending <= 1'b1;
        end

        else if (dut.bit_done && ack_read_pending) begin

            if (dut.bit_rx_bit == 1'b0)
                $display("ACK VERIFIED: Slave acknowledged the byte");
            else
                $display("NACK DETECTED: Slave did not acknowledge");

            ack_read_pending <= 1'b0;
        end
    end
end

always @(posedge clk) begin
    if (dut.byte_ack_error == 1'b1) begin
        $display("SUCCESS: Byte Controller detected NACK!");
        $display("ACK ERROR = %b", dut.byte_ack_error);
    end
end

endmodule



















