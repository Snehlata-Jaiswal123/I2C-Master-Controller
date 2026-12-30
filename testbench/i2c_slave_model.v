`timescale 1ns/1ps

module i2c_slave_model (

    input wire scl,
    inout wire sda,

    input wire read_mode,
    input wire [7:0] slave_data,

    output reg [7:0] received_data,
    output reg start_detected,
    output reg stop_detected

);

    // Internal registers
    reg sda_drive_low;
    reg [7:0] shift_reg;
    reg [7:0] tx_shift_reg;

    integer bit_count;
    reg ack_phase;

    // Open-drain SDA
    assign sda = sda_drive_low ? 1'b0 : 1'bz;

    // Initialisation
    initial begin
        sda_drive_low = 1'b0;
        shift_reg = 8'b0;
        tx_shift_reg = 8'b0;

        bit_count = 0;
        ack_phase = 1'b0;

        received_data = 8'b0;
        start_detected = 1'b0;
        stop_detected = 1'b0;
    end

    // START detection
    always @(negedge sda) begin
        if (scl === 1'b1) begin

            start_detected = 1'b1;
            stop_detected = 1'b0;

            shift_reg = 8'b0;
            bit_count = 0;
            ack_phase = 1'b0;

            sda_drive_low = 1'b0;

            // Prepare data for READ operation
            if (read_mode)
                tx_shift_reg = slave_data;

            $display("SLAVE: START detected");

        end
    end

    // STOP detection
    always @(posedge sda) begin
        if (start_detected && scl === 1'b1) begin

            stop_detected = 1'b1;
            start_detected = 1'b0;

            sda_drive_low = 1'b0;
            bit_count = 0;
            ack_phase = 1'b0;

            $display("SLAVE: STOP detected");

        end
    end

    // Receive data or count transmitted bits
    always @(posedge scl) begin

        if (start_detected && !stop_detected) begin

            // WRITE: receive data from master
            if (!read_mode && bit_count < 8) begin

                shift_reg = {shift_reg[6:0], sda};
                bit_count = bit_count + 1;

                if (bit_count == 8) begin

                    received_data = shift_reg;

                    $display("SLAVE: Received Byte = %h",
                             received_data);

                end

            end

            // READ: count bits transmitted to master
            else if (read_mode && bit_count < 8) begin

                bit_count = bit_count + 1;

            end

        end

    end

    // Slave transmission and ACK generation
    always @(negedge scl) begin

        if (start_detected && !stop_detected) begin

            // READ: transmit data MSB first
            if (read_mode) begin

                if (bit_count < 8) begin

                    if (tx_shift_reg[7-bit_count] == 1'b0)
                        sda_drive_low = 1'b1;
                    else
                        sda_drive_low = 1'b0;

                end
                else begin

                    // Release SDA for master's ACK/NACK
                    sda_drive_low = 1'b0;

                end

            end

            // WRITE: send slave ACK after 8 bits
            else begin

                if (bit_count == 8 && !ack_phase) begin

                    sda_drive_low = 1'b1;
                    ack_phase = 1'b1;

                    $display("SLAVE: Sending ACK");

                end

                // Release SDA after ninth clock
                else if (ack_phase) begin

                    sda_drive_low = 1'b0;
                    ack_phase = 1'b0;
                    bit_count = 9;

                    $display("SLAVE: ACK completed");

                end

            end

        end

    end

endmodule





