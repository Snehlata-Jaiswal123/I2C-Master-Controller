
`timescale 1ns/1ps

module i2c_bit_controller_tb;

    reg clk;
    reg rst_n;
    reg tick;

    reg cmd_valid;
    reg [1:0] cmd;

    reg tx_bit;
    reg slave_drive_low;

    wire sda_drive_low;
    wire scl_drive_low;
    wire rx_bit;
    wire busy;
    wire done;
    integer start_count;
integer stop_count;

    // Pull-up model for I2C SDA and SCL
    tri1 sda;
    tri1 scl;

    // Open-drain bus connections
    assign sda = sda_drive_low ? 1'b0 : 1'bz;
    assign sda = slave_drive_low ? 1'b0 : 1'bz;

    assign scl = scl_drive_low ? 1'b0 : 1'bz;

    // Device Under Test
    i2c_bit_controller DUT (
        .clk(clk),
        .rst_n(rst_n),
        .tick(tick),
        .cmd_valid(cmd_valid),
        .cmd(cmd),
        .tx_bit(bit_tx_bit),
        .sda_in(sda),
        .scl_in(scl),
        .sda_drive_low(sda_drive_low),
        .scl_drive_low(scl_drive_low),
        .rx_bit(rx_bit),
        .busy(busy),
        .done(done)
    );

    // Generate system clock
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Generate periodic timing pulses
    integer tick_count;

    initial begin
        tick = 0;
        tick_count = 0;
    end

    always @(posedge clk) begin
        tick <= 0;

        if (tick_count == 3) begin
            tick <= 1;
            tick_count <= 0;
        end
        else begin
            tick_count <= tick_count + 1;
        end
    end

    // Task to issue a command
    task send_command;
        input [1:0] command;
        begin
            @(negedge clk);
            cmd = command;
            cmd_valid = 1;

            @(negedge clk);
            cmd_valid = 0;

            wait(done == 1);
            @(negedge clk);
        end
    endtask

    // Test sequence
    initial begin

        rst_n = 0;
cmd_valid = 0;
cmd = 0;
tx_bit = 0;
slave_drive_low = 0;

// Initialize START and STOP counters
start_count = 0;
stop_count = 0;

#20;
rst_n = 1;
       // Reset counters before START tests
start_count = 0;
stop_count = 0;

// Test START
$display("Testing START");
send_command(2'b00);


        // Test REPEATED START
$display("Testing REPEATED START");
send_command(2'b00);

if (start_count == 2 && stop_count == 0)
    $display("REPEATED START TEST PASSED");
else
    $display("REPEATED START TEST FAILED");


        // Test WRITE bit 1
        $display("Testing WRITE bit 1");
        tx_bit = 1;
        send_command(2'b10);

        // Test WRITE bit 0
        $display("Testing WRITE bit 0");
        tx_bit = 0;
        send_command(2'b10);

        // Test READ bit (slave sends 0)
        $display("Testing READ bit");
        slave_drive_low = 1;
        send_command(2'b11);

        if (rx_bit == 0)
            $display("READ TEST PASSED");
        else
            $display("READ TEST FAILED");

        slave_drive_low = 0;

        // Test STOP
        $display("Testing STOP");
        send_command(2'b01);
        $display("================================");
$display("ALL BIT CONTROLLER TESTS COMPLETED");
$display("================================");

$finish;
    end
        

    // Waveform generation
    initial begin
        $dumpfile("i2c_bit_controller.vcd");
        $dumpvars(0, i2c_bit_controller_tb);
    end

    // Monitor
    initial begin
        $monitor("Time=%0t cmd=%b busy=%b done=%b SDA=%b SCL=%b RX=%b",
                 $time, cmd, busy, done, sda, scl, rx_bit);
    end


    // Detect START condition
always @(negedge sda) begin
    #1;
    if (scl == 1'b1) begin
        start_count = start_count + 1;
        $display("START DETECTED: count=%0d", start_count);
    end
end

// Detect STOP condition
always @(posedge sda) begin
    #1;
    if (scl == 1'b1) begin
        stop_count = stop_count + 1;
        $display("STOP DETECTED: count=%0d", stop_count);
    end
end

endmodule











