
`timescale 1ns/1ps

module i2c_byte_controller_tb;

    // Clock and reset
    reg clk;
    reg rst_n;

    // Byte Controller inputs
    reg start;
    reg rw;
    reg [7:0] data_in;
    reg send_nack;


    // Byte Controller outputs
    wire [7:0] data_out;
    wire busy;
    wire done;
    wire ack_error;

    // Bit Controller interface
    wire bit_cmd_valid;
    wire [1:0] bit_cmd;
    wire bit_tx_bit;

    wire bit_rx_bit;
    wire bit_done;

    // Timing signal
    reg tick;

    // I2C bus signals
    tri1 sda;
    tri1 scl;

    wire sda_drive_low;
    wire scl_drive_low;

    // Slave response
    reg slave_drive_low;
    reg [7:0] slave_data;
    integer i;

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
        
    end

    // Tick generation
    initial begin
        tick = 0;
        forever begin
            repeat (4) @(posedge clk);
            tick = 1;
            @(posedge clk);
            tick = 0;
        end
    end

    // Open-drain bus connections
    assign sda = sda_drive_low ? 1'b0 : 1'bz;
    assign scl = scl_drive_low ? 1'b0 : 1'bz;

    assign sda = slave_drive_low ? 1'b0 : 1'bz;



    // Byte Controller instance

    i2c_byte_controller uut_byte (

        .clk(clk),
        .rst_n(rst_n),

        .start(start),
        .rw(rw),
        .data_in(data_in),
        .send_nack(send_nack),

        .data_out(data_out),
        .busy(busy),
        .done(done),
        .ack_error(ack_error),

        .bit_cmd_valid(bit_cmd_valid),
        .bit_cmd(bit_cmd),
        .bit_tx_bit(bit_tx_bit),

        .bit_rx_bit(bit_rx_bit),
        .bit_done(bit_done)

    );

    // Bit Controller instance

    i2c_bit_controller uut_bit (

        .clk(clk),
        .rst_n(rst_n),

        .tick(tick),
        .cmd_valid(bit_cmd_valid),
        .cmd(bit_cmd),

        .tx_bit(bit_tx_bit),
        .sda_in(sda),
        .scl_in(scl),
        .sda_drive_low(sda_drive_low),
        .scl_drive_low(scl_drive_low),

        .rx_bit(bit_rx_bit),
        .busy(),
        .done(bit_done)

    );

    // Test stimulus

    initial begin
        $dumpfile("i2c_byte_controller.vcd");
        $dumpvars(0, i2c_byte_controller_tb);


        // Initialize inputs
        rst_n = 0;
        start = 0;
        rw = 0;
        data_in = 8'b10110010;
        send_nack = 0;
        slave_drive_low = 0;

        // Apply reset
        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        // Start WRITE operation
        @(negedge clk);
        start = 1;

        @(negedge clk);
        start = 0;

        $display("Starting 8-bit WRITE test...");

        // Wait until Byte Controller requests ACK reading
        wait(bit_cmd_valid && bit_cmd == 2'b11);

        // Slave sends ACK by pulling SDA LOW
        slave_drive_low = 1;

        // Wait for byte transfer completion
        wait(done == 1);

        if (ack_error == 0)
            $display("WRITE TEST PASSED: Slave ACK received.");
        else
            $display("WRITE TEST FAILED: Slave NACK received.");

        $display("Transmitted data: %b", data_in);

        
        // Start READ operation

slave_drive_low=0;
#50;

$display("Day 4 WRITE test finished.");

// --------------------------------
// DAY 4: READ TEST
// --------------------------------

$display("Starting 8-bit READ test...");

// Data that our simulated slave will transmit
slave_data = 8'b10110101;

// Configure controller for READ operation
rw = 1;
data_in = 8'b00000000;
send_nack = 0;

// Give master a start command
@(negedge clk);
start = 1;

@(negedge clk);
start = 0;

// Slave sends 8 bits, MSB first
for (i = 7; i >= 0; i = i - 1) begin

    // Wait until master requests one bit
    wait(bit_cmd_valid && bit_cmd == 2'b11);

    // Slave drives the required bit on SDA
    slave_drive_low = ~slave_data[i];

    // Wait until master finishes reading this bit
    wait(bit_done == 1);

    // Release SDA
    slave_drive_low = 0;

end

// Wait for complete byte transfer
wait(done == 1);

if (data_out == slave_data)
    $display("READ TEST PASSED: Correct data received.");
else
    $display("READ TEST FAILED: Incorrect data received.");

$display("Expected data: %b", slave_data);
$display("Received data: %b", data_out);

#50;
$display("Day 4 READ test finished.");

$finish;

end

    // Simulation watchdog
    initial begin
        #100000;
        $display("ERROR: Simulation timeout!");
        $finish;
    end

endmodule




