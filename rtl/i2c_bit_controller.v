
module i2c_bit_controller (
    input wire clk,
    input wire rst_n,

    input wire tick,
    input wire cmd_valid,
    input wire [1:0] cmd,

    input wire tx_bit,
    input wire sda_in,

    output reg sda_drive_low,
    output reg scl_drive_low,

    output reg rx_bit,
    output wire busy,
    output wire done
);

    // Command definitions
    localparam CMD_START = 2'b00;
    localparam CMD_STOP  = 2'b01;
    localparam CMD_WRITE = 2'b10;
    localparam CMD_READ  = 2'b11;

    // FSM state definitions
    localparam IDLE   = 4'd0;
    localparam START_A = 4'd1;
    localparam START_B = 4'd2;
    localparam STOP_A  = 4'd3;
    localparam STOP_B  = 4'd4;
    localparam STOP_C  = 4'd5;
    localparam WRITE_A = 4'd6;
    localparam WRITE_B = 4'd7;
    localparam READ_A  = 4'd8;
    localparam READ_B  = 4'd9;
    localparam DONE    = 4'd10;

    reg [3:0] state;

    // Sequential FSM logic
    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            state  <= IDLE;
            rx_bit <= 1'b0;
        end

        else begin

            case (state)

                IDLE: begin
                    if (cmd_valid) begin

                        case (cmd)

                            CMD_START: state <= START_A;
                            CMD_STOP:  state <= STOP_A;
                            CMD_WRITE: state <= WRITE_A;
                            CMD_READ:  state <= READ_A;

                            default: state <= IDLE;

                        endcase
                    end
                end

                START_A: begin
                    if (tick)
                        state <= START_B;
                end

                START_B: begin
                    if (tick)
                        state <= DONE;
                end

                STOP_A: begin
                    if (tick)
                        state <= STOP_B;
                end

                STOP_B: begin
                    if (tick)
                        state <= STOP_C;
                end

                STOP_C: begin
                    if (tick)
                        state <= DONE;
                end

                WRITE_A: begin
                    if (tick)
                        state <= WRITE_B;
                end

                WRITE_B: begin
                    if (tick)
                        state <= DONE;
                end

                READ_A: begin
                    if (tick)
                        state <= READ_B;
                end

                READ_B: begin
                    if (tick) begin
                        rx_bit <= sda_in;
                        state <= DONE;
                    end
                end

                DONE: begin
                    state <= IDLE;
                end

                default: state <= IDLE;

            endcase
        end
    end

    // Combinational output logic
    always @(*) begin

        // Default: release both bus lines
        sda_drive_low = 1'b0;
        scl_drive_low = 1'b0;

        case (state)

            START_A: begin
                // Bus lines released
            end

            START_B: begin
                // SDA LOW while SCL HIGH
                sda_drive_low = 1'b1;
            end

            STOP_A: begin
                // Both lines LOW
                sda_drive_low = 1'b1;
                scl_drive_low = 1'b1;
            end

            STOP_B: begin
                // SDA LOW while SCL HIGH
                sda_drive_low = 1'b1;
            end

            STOP_C: begin
                // Release SDA to generate STOP
            end

            WRITE_A: begin
                // SCL LOW, transmit data bit
                scl_drive_low = 1'b1;
                sda_drive_low = ~tx_bit;
            end

            WRITE_B: begin
                // SCL HIGH, keep data stable
                sda_drive_low = ~tx_bit;
            end

            READ_A: begin
                // SCL LOW, release SDA
                scl_drive_low = 1'b1;
            end

            READ_B: begin
                // SCL HIGH, sample SDA
            end

            default: begin
                // Release both lines
            end

        endcase
    end

    // Status outputs
    assign busy = (state != IDLE && state != DONE);
    assign done = (state == DONE);

endmodule
