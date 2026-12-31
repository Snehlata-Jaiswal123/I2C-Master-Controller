`timescale 1ns/1ps

module i2c_apb_top (

    // Clock and Reset
    input wire clk,
    input wire rst_n,

    // APB Interface
    input wire PSEL,
    input wire PENABLE,
    input wire PWRITE,
    input wire [7:0] PADDR,
/* verilator lint_off UNUSEDSIGNAL */
input wire [31:0] PWDATA,
/* verilator lint_on UNUSEDSIGNAL */
    output wire [31:0] PRDATA,
    output wire PREADY,
    output wire PSLVERR,
// I2C Interface
input wire sda_in,
input wire scl_in,
output wire sda_drive_low,
output wire scl_drive_low
);


    // --------------------------------
    // Internal Signal Declarations
    // --------------------------------

    // Top-Level FSM States
    localparam IDLE       = 3'b000;
    localparam START      = 3'b001;
    localparam FIFO_READ  = 3'b010;
    localparam FIFO_WAIT  = 3'b011;
    localparam BYTE_START = 3'b100;
    localparam TRANSFER   = 3'b101;
    localparam STOP       = 3'b110;
    localparam FINISH     = 3'b111;

    // FSM registers
    reg [2:0] state;
    reg [2:0] next_state;

    // Clock divider
    wire tick;
    wire scl_clk;
    reg scl_clk_d;

    // APB signals
    /* verilator lint_off UNUSEDSIGNAL */
    wire [7:0] ctrl;
    /* verilator lint_on UNUSEDSIGNAL */
    wire [7:0] tx_data;
    wire tx_write;

    // FIFO signals
    wire [7:0] tx_fifo_data;
    wire tx_fifo_full;
    wire tx_fifo_empty;
    wire tx_fifo_rd_en;
    wire tx_fifo_wr_en;
    assign tx_fifo_wr_en = tx_write & ~tx_fifo_full;
    wire rx_valid;

    // Byte controller signals
    wire [7:0] byte_data_out;
    wire [7:0] byte_data_in;
    wire byte_busy;
    wire byte_done;
    wire byte_ack_error;

    assign byte_data_in = tx_fifo_data;
    reg transaction_rw;
    assign rx_valid = byte_done & transaction_rw;

    wire bit_cmd_valid;
    wire [1:0] bit_cmd;
    wire bit_tx_bit;

    // Bit controller signals
    wire bit_rx_bit;
    wire bit_busy;
    wire bit_done;
    wire selected_cmd_valid;
    wire [1:0] selected_cmd;
    wire selected_tx_bit;

    // Other control signals
    reg byte_start;
    
    reg transaction_nack;

    reg start_previous;
    wire start_request;

    wire unused_pwd_data = |PWDATA[31:8];

    // Command selection for Bit Controller
    assign selected_cmd_valid =
        ((state == START || state == STOP) && !bit_busy && !bit_done) ||
        ((state == TRANSFER) && bit_cmd_valid);

    assign selected_cmd =
        (state == START) ? 2'b00 :
        (state == STOP)  ? 2'b01 :
                           bit_cmd;

    assign selected_tx_bit = bit_tx_bit;

// --------------------------------
// Store Transaction Settings
// --------------------------------

always @(posedge clk or negedge rst_n) begin

    if (!rst_n) begin
        transaction_rw   <= 1'b0;
        transaction_nack <= 1'b0;
    end

    else if (state == IDLE && start_request) begin
        transaction_rw   <= ctrl[1];
        transaction_nack <= ctrl[2];
    end

end

assign start_request = ctrl[0] & ~start_previous;

reg tx_fifo_read;
assign tx_fifo_rd_en = tx_fifo_read;


// --------------------------------
// Clock Divider
// --------------------------------

clock_divider #(
    .CLK_FREQ_HZ(50000000),
    .I2C_FREQ_HZ(100000)
) clk_div_inst (
    .clk(clk),
    .rst_n(rst_n),
    .scl_clk(scl_clk)
);

// Generate tick pulse
always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        scl_clk_d <= 1'b0;
    else
        scl_clk_d <= scl_clk;
end

assign tick = scl_clk & ~scl_clk_d;


// --------------------------------
// APB Register Interface
// --------------------------------

apb_registers apb_inst (
    .PCLK(clk),
    .PRESETn(rst_n),

    .PSEL(PSEL),
    .PENABLE(PENABLE),
    .PWRITE(PWRITE),
    .PADDR(PADDR),
    .PWDATA(PWDATA),

    .PRDATA(PRDATA),
    .PREADY(PREADY),
    .PSLVERR(PSLVERR),

    .busy(byte_busy),
    .done(byte_done),
    .ack_error(byte_ack_error),
    .rx_data(byte_data_out),
    .rx_valid(rx_valid),

    .ctrl(ctrl),
    .tx_data(tx_data),
    .tx_write(tx_write)
);

// --------------------------------
// Top-Level FSM Next State Logic
// --------------------------------

always @(*) begin

    next_state = state;

    case (state)

        IDLE: begin
            if (start_request)
                next_state = START;
        end

        START: begin
            if (bit_done)
                next_state = transaction_rw ? BYTE_START : FIFO_READ;
        end

        FIFO_READ: begin
    if (!tx_fifo_empty)
        next_state = FIFO_WAIT;
end

        FIFO_WAIT: begin
            next_state = BYTE_START;
        end

        BYTE_START: begin
            next_state = TRANSFER;
        end

        TRANSFER: begin
            if (byte_done)
                next_state = STOP;
        end

        STOP: begin
            if (bit_done)
                next_state = FINISH;
        end

        FINISH: begin
            next_state = IDLE;
        end

        default: begin
            next_state = IDLE;
        end

    endcase

end
// --------------------------------
// Top-Level FSM Output Logic
// --------------------------------

always @(*) begin

    // Default values
    byte_start   = 1'b0;
    tx_fifo_read = 1'b0;

    case (state)

        FIFO_READ: begin
            tx_fifo_read = 1'b1;
        end

        BYTE_START: begin
            byte_start = 1'b1;
        end

        default: begin
            // No operation
        end

    endcase

end


// --------------------------------
// FSM State Register
// --------------------------------

always @(posedge clk or negedge rst_n) begin

    if (!rst_n) begin
        state <= IDLE;
        start_previous <= 1'b0;
    end

    else begin
        state <= next_state;
        start_previous <= ctrl[0];
    end

end


// TX FIFO
sync_fifo #(
    .DATA_WIDTH(8),
    .DEPTH(4)
) tx_fifo_inst (
    .clk(clk),
    .rst_n(rst_n),
    .wr_en(tx_fifo_wr_en),
    .rd_en(tx_fifo_rd_en),
    .din(tx_data),
    .dout(tx_fifo_data),
    .full(tx_fifo_full),
    .empty(tx_fifo_empty)
);

// Byte Controller
i2c_byte_controller byte_ctrl_inst (
    .clk(clk),
    .rst_n(rst_n),

    .start(byte_start),
    .rw(transaction_rw),
    .data_in(byte_data_in),
    .send_nack(transaction_nack),

    .data_out(byte_data_out),
    .busy(byte_busy),
    .done(byte_done),
    .ack_error(byte_ack_error),

    .bit_cmd_valid(bit_cmd_valid),
    .bit_cmd(bit_cmd),
    .bit_tx_bit(bit_tx_bit),

    .bit_rx_bit(bit_rx_bit),
    .bit_done(bit_done)
);

// --------------------------------
// I2C Bit Controller
// --------------------------------

i2c_bit_controller bit_ctrl_inst (
    .clk(clk),
    .rst_n(rst_n),

    .tick(tick),

    .cmd_valid(selected_cmd_valid),
    .cmd(selected_cmd),
    .tx_bit(selected_tx_bit),
.sda_in(sda_in),
.scl_in(scl_in),

.sda_drive_low(sda_drive_low),
    .scl_drive_low(scl_drive_low),

    .rx_bit(bit_rx_bit),
    .busy(bit_busy),
    .done(bit_done)
);
endmodule


























