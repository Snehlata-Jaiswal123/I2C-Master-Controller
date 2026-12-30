module i2c_bit_controller (
    input wire clk,
    input wire rst_n,

    input wire tick,
    input wire cmd_valid,
    input wire [1:0] cmd,

    input wire tx_bit,
input wire sda_in,
input wire scl_in,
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

    // FSM states
    localparam IDLE    = 4'd0;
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
    localparam RSTART_A = 4'd11;
localparam RSTART_B = 4'd12;
localparam RSTART_C = 4'd13;

    reg [3:0] state;

    // Retain SDA level between commands
    reg bus_active;
    reg hold_sda_low;

    // Sequential FSM logic
    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            state        <= IDLE;
            rx_bit       <= 1'b0;
            bus_active   <= 1'b0;
            hold_sda_low <= 1'b0;
        end

        else begin

            case (state)

                IDLE: begin
                    if (cmd_valid) begin
                        case (cmd)
                            CMD_START: state <= bus_active ? RSTART_A : START_A;
                            CMD_STOP:  state <= STOP_A;
                            CMD_WRITE: state <= WRITE_A;
                            CMD_READ:  state <= READ_A;
                            default:   state <= IDLE;
                        endcase
                    end
                end

                START_A: begin
                     if (tick && scl_in)
                        state <= START_B;
                end

                START_B: begin
    if (tick && scl_in) begin
        state        <= DONE;
        bus_active   <= 1'b1;
        hold_sda_low <= 1'b1;
    end
end
RSTART_A: begin
    if (tick)
        state <= RSTART_B;
end

RSTART_B: begin
    if (tick && scl_in)
        state <= RSTART_C;
end

RSTART_C: begin
    if (tick && scl_in) begin
        state        <= DONE;
        bus_active   <= 1'b1;
        hold_sda_low <= 1'b1;
    end
end

                STOP_A: begin
                    if (tick)
                        state <= STOP_B;
                end

                STOP_B: begin
                    if (tick && scl_in)
                        state <= STOP_C;
                end

                STOP_C: begin
                    if (tick && scl_in) begin
                        state        <= DONE;
                        bus_active   <= 1'b0;
                        hold_sda_low <= 1'b0;
                    end
                end

                WRITE_A: begin
                    if (tick)
                        state <= WRITE_B;
                end

               WRITE_B: begin
    if (tick && scl_in) begin
        state        <= DONE;
        hold_sda_low <= ~tx_bit;
    end
end

                READ_A: begin
                    if (tick)
                        state <= READ_B;
                end

                READ_B: begin
                    if (tick && scl_in) begin
                        rx_bit       <= sda_in;
                        hold_sda_low <= 1'b0;
                        state        <= DONE;
                    end
                end

                DONE: begin
                    state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                end

            endcase
        end
    end

    // Combinational output logic
    always @(*) begin

        // Preserve SDA between commands while bus is active
        sda_drive_low = bus_active ? hold_sda_low : 1'b0;
        scl_drive_low = 1'b0;

        case (state)

            START_A: begin
                sda_drive_low = 1'b0;
                scl_drive_low = 1'b0;
            end

            START_B: begin
                sda_drive_low = 1'b1;
                scl_drive_low = 1'b0;
            end

            RSTART_A: begin
    sda_drive_low = 1'b0;
    scl_drive_low = 1'b1;
end

RSTART_B: begin
    sda_drive_low = 1'b0;
    scl_drive_low = 1'b0;
end

RSTART_C: begin
    sda_drive_low = 1'b1;
    scl_drive_low = 1'b0;
end

            STOP_A: begin
                sda_drive_low = 1'b1;
                scl_drive_low = 1'b1;
            end

            STOP_B: begin
                sda_drive_low = 1'b1;
                scl_drive_low = 1'b0;
            end

            STOP_C: begin
                sda_drive_low = 1'b0;
                scl_drive_low = 1'b0;
            end

            WRITE_A: begin
                sda_drive_low = ~tx_bit;
                scl_drive_low = 1'b1;
            end

            WRITE_B: begin
                sda_drive_low = ~tx_bit;
                scl_drive_low = 1'b0;
            end

            READ_A: begin
                sda_drive_low = 1'b0;
                scl_drive_low = 1'b1;
            end

            READ_B: begin
                sda_drive_low = 1'b0;
                scl_drive_low = 1'b0;
            end

            default: begin
                // Keep retained SDA level
            end

        endcase
    end

    // Status outputs
    assign busy = (state != IDLE && state != DONE);
    assign done = (state == DONE);

endmodule




