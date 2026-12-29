
module i2c_byte_controller (

    // System signals
    input wire clk,
    input wire rst_n,

    // Byte Controller inputs
    input wire start,
    input wire rw,
    input wire [7:0] data_in,
    input wire send_nack,

    // Byte Controller outputs
    output reg [7:0] data_out,
    output reg busy,
    output reg done,
    output reg ack_error,

    // Interface with Bit Controller
    output reg bit_cmd_valid,
    output reg [1:0] bit_cmd,
    output reg bit_tx_bit,

    input wire bit_rx_bit,
    input wire bit_done

);


// FSM state declarations

localparam IDLE          = 4'd0;
localparam LOAD          = 4'd1;

localparam WRITE_START   = 4'd2;
localparam WRITE_WAIT    = 4'd3;

localparam READ_START    = 4'd4;
localparam READ_WAIT     = 4'd5;

localparam ACK_START     = 4'd6;
localparam ACK_WAIT      = 4'd7;

localparam SEND_ACK_START = 4'd8;
localparam SEND_ACK_WAIT  = 4'd9;

localparam COMPLETE      = 4'd10;

// Internal registers

reg [3:0] state;
reg [7:0] shift_reg;
reg [2:0] bit_count;

always @(posedge clk or negedge rst_n) begin

    // Active-low reset
    if (!rst_n) begin
        state         <= IDLE;
        shift_reg     <= 8'b0;
        bit_count     <= 3'd0;
        data_out      <= 8'b0;
        busy          <= 1'b0;
        done          <= 1'b0;
        ack_error     <= 1'b0;

        bit_cmd_valid <= 1'b0;
        bit_cmd       <= 2'b00;
        bit_tx_bit    <= 1'b0;
    end

    else begin

        // Default values
        done          <= 1'b0;
        bit_cmd_valid <= 1'b0;

        case (state)

            // Wait for a new byte request
            IDLE: begin
                busy <= 1'b0;

                if (start) begin
                    busy  <= 1'b1;
                    state <= LOAD;
                end
            end

            // Load the byte and initialize counter
            LOAD: begin
                shift_reg <= data_in;
                bit_count <= 3'd7;
                ack_error <= 1'b0;

                if (rw == 1'b0)
                    state <= WRITE_START;
                else
                    state <= READ_START;
            end

            // Start transmitting one bit
            WRITE_START: begin
                bit_cmd       <= 2'b10;
                bit_tx_bit    <= shift_reg[7];
                bit_cmd_valid <= 1'b1;

                state <= WRITE_WAIT;
            end

            // Wait for bit transmission to finish
            WRITE_WAIT: begin
                if (bit_done) begin

                    if (bit_count == 0) begin
                        state <= ACK_START;
                    end
                    else begin
                        shift_reg <= {shift_reg[6:0], 1'b0};
                        bit_count <= bit_count - 1'b1;
                        state <= WRITE_START;
                    end

                end
            end

            // Start receiving one bit
            READ_START: begin
                bit_cmd       <= 2'b11;
                bit_cmd_valid <= 1'b1;

                state <= READ_WAIT;
            end

            // Wait for received bit
            READ_WAIT: begin
                if (bit_done) begin

                    if (bit_count == 0) begin
                        data_out <= {shift_reg[6:0], bit_rx_bit};
                        state <= SEND_ACK_START;
                    end
                    else begin
                        shift_reg <= {shift_reg[6:0], bit_rx_bit};
                        bit_count <= bit_count - 1'b1;
                        state <= READ_START;
                    end

                end
            end

            // Read slave ACK/NACK after WRITE
            ACK_START: begin
                bit_cmd       <= 2'b11;
                bit_cmd_valid <= 1'b1;

                state <= ACK_WAIT;
            end

            ACK_WAIT: begin
                if (bit_done) begin
                    ack_error <= bit_rx_bit;
                    state <= COMPLETE;
                end
            end

            // Master sends ACK or NACK after READ
            SEND_ACK_START: begin
                bit_cmd       <= 2'b10;
                bit_tx_bit    <= send_nack;
                bit_cmd_valid <= 1'b1;

                state <= SEND_ACK_WAIT;
            end

            SEND_ACK_WAIT: begin
                if (bit_done) begin
                    state <= COMPLETE;
                end
            end

            // Finish the byte operation
            COMPLETE: begin
                busy  <= 1'b0;
                done  <= 1'b1;
                state <= IDLE;
            end

            default: begin
                state <= IDLE;
                busy  <= 1'b0;
            end

        endcase
    end
end
endmodule

