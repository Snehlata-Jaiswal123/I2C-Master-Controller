
`timescale 1ns/1ps

module i2c_slave_model #(
    parameter SEND_ACK = 1'b1
) (
    input wire scl,
    inout wire sda,

    input wire read_mode,
    input wire [7:0] slave_data,

    output reg [7:0] received_data,
    output reg start_detected,
    output reg stop_detected
);

    reg sda_drive_low;
    reg [7:0] shift_reg;
    reg [7:0] tx_shift_reg;

    integer bit_count;
    reg ack_phase;
    reg detector_enabled;

    // Open-drain SDA
    assign sda = sda_drive_low ? 1'b0 : 1'bz;

    initial begin
        sda_drive_low = 1'b0;
        shift_reg = 8'b0;
        tx_shift_reg = 8'b0;

        bit_count = 0;
        ack_phase = 1'b0;

        received_data = 8'b0;
        start_detected = 1'b0;
        stop_detected = 1'b0;
        detector_enabled = 1'b0;
#10 detector_enabled = 1'b1;

    end


   // START detection
always @(negedge sda) begin
    #1;

    if (detector_enabled && scl === 1'b1) begin
        start_detected = 1'b1;
        stop_detected = 1'b0;

        shift_reg = 8'b0;
        bit_count = 0;
        ack_phase = 1'b0;

        sda_drive_low = 1'b0;

        if (read_mode)
            tx_shift_reg = slave_data;

        $display("SLAVE: START detected");
    end
end

  
    // Receive data or count transmitted bits
always @(posedge scl) begin
    if (start_detected && !stop_detected) begin

        if (!read_mode && bit_count < 8) begin
            shift_reg = {shift_reg[6:0], sda};
            bit_count = bit_count + 1;

            $display("SLAVE SAMPLE: BIT=%0d | SDA=%b | SHIFT=%b | TIME=%0t",
                     bit_count-1, sda, shift_reg, $time);

            if (bit_count == 8) begin
                received_data = shift_reg;

                $display("SLAVE: Received Byte = %h",
                         received_data);
            end
        end

        else if (read_mode && bit_count < 8) begin
            bit_count = bit_count + 1;
        end

    end
end
    
    // STOP detection
always @(posedge sda) begin

    // Allow simultaneous SDA/SCL updates to settle
    #1;

    if (detector_enabled && start_detected && scl === 1'b1) begin
        stop_detected = 1'b1;
        start_detected = 1'b0;

        sda_drive_low = 1'b0;
        bit_count = 0;
        ack_phase = 1'b0;

        $display("SLAVE: STOP detected");
    end
end

    // Slave transmission and ACK/NACK generation
    always @(negedge scl) begin
        if (start_detected && !stop_detected) begin

            if (read_mode) begin

                if (bit_count < 8) begin
                    sda_drive_low =
                        (tx_shift_reg[7-bit_count] == 1'b0);
                end
                else begin
                    sda_drive_low = 1'b0;
                end

            end
            else begin

                if (bit_count == 8 && !ack_phase) begin

                    // ACK = pull SDA LOW
                    // NACK = release SDA
                    sda_drive_low = SEND_ACK ? 1'b1 : 1'b0;

                    ack_phase = 1'b1;

                    if (SEND_ACK)
                        $display("SLAVE: Sending ACK");
                    else
                        $display("SLAVE: Sending NACK");

                end

                else if (ack_phase) begin

                    sda_drive_low = 1'b0;
                    ack_phase = 1'b0;
                    bit_count = 9;

                    $display("SLAVE: ACK/NACK completed");

                end

            end
        end
    end

endmodule












