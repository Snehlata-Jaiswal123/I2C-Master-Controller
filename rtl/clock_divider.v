
`timescale 1ns/1ps

module clock_divider #(
    parameter CLK_FREQ_HZ = 50000000,
    parameter I2C_FREQ_HZ = 100000
)(
    input wire clk,
    input wire rst_n,
    output reg scl_clk
);

    // Calculate input clock cycles per half period
    localparam integer HALF_PERIOD =
        CLK_FREQ_HZ / (2 * I2C_FREQ_HZ);

    // Calculate the minimum counter width
    localparam integer COUNT_WIDTH =
        (HALF_PERIOD > 1) ? $clog2(HALF_PERIOD) : 1;

    // Counter sized according to the required divider
    reg [COUNT_WIDTH-1:0] count;

    // Clock divider logic
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count   <= 0;
            scl_clk <= 0;
        end
        else begin
            if (count == COUNT_WIDTH'(HALF_PERIOD - 1)) begin
                count   <= 0;
                scl_clk <= ~scl_clk;
            end
            else begin
                count <= count + 1'b1;
            end
        end
    end

endmodule




