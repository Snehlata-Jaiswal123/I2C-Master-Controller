`timescale 1ns/1ps
/* verilator lint_off UNUSEDSIGNAL */
module apb_registers (

    


    // APB interface
    input wire PCLK,
    input wire PRESETn,
    input wire PSEL,
    input wire PENABLE,
    input wire PWRITE,
    input wire [7:0] PADDR,
    input wire [31:0] PWDATA,

    output reg [31:0] PRDATA,
    output wire PREADY,
    output reg PSLVERR,

    // I2C controller interface
    input wire busy,
    input wire done,
    input wire ack_error,
    input wire [7:0] rx_data,
    input wire rx_valid,

    output reg [7:0] ctrl,
    output reg [7:0] tx_data,
    output reg tx_write
);

/* verilator lint_on UNUSEDSIGNAL */

    // Register addresses
    localparam CTRL   = 8'h00;
    localparam STATUS = 8'h04;
    localparam TXDATA = 8'h08;
    localparam RXDATA = 8'h0C;

    // APB peripheral is always ready
    assign PREADY = 1'b1;

    // Internal receive register
    reg [7:0] rx_data_reg;

    // APB read logic
    always @(*) begin

        PRDATA = 32'h00000000;
        PSLVERR = 1'b0;

        if (PSEL && PENABLE) begin

            case (PADDR)

                CTRL: begin
                    PRDATA = {24'b0, ctrl};
                end

                STATUS: begin
                    PRDATA = {29'b0,ack_error,done,busy};
                end

                TXDATA: begin
                    PRDATA = {24'b0, tx_data};
                end

                RXDATA: begin
                    PRDATA = {24'b0, rx_data_reg};
                end

                default: begin
                    PRDATA = 32'h00000000;
                    PSLVERR = 1'b1;
                end

            endcase

            // STATUS and RXDATA are read-only
            if (PWRITE && (PADDR == STATUS || PADDR == RXDATA))
                PSLVERR = 1'b1;

        end
    end

    // APB write logic and receive data storage
    always @(posedge PCLK or negedge PRESETn) begin

        if (!PRESETn) begin

            ctrl        <= 8'h00;
            tx_data     <= 8'h00;
            tx_write    <= 1'b0;
            rx_data_reg <= 8'h00;

        end
        else begin

            tx_write <= 1'b0;

            // Capture received I2C data
            if (rx_valid)
                rx_data_reg <= rx_data;

            // APB write transaction
            if (PSEL && PENABLE && PWRITE && !PSLVERR) begin

                case (PADDR)

                    CTRL: begin
                        ctrl <= PWDATA[7:0];
                    end

                    TXDATA: begin
                        tx_data  <= PWDATA[7:0];
                        tx_write <= 1'b1;
                    end

                    default: begin
                        // No operation
                    end

                endcase

            end

        end
    end


endmodule
