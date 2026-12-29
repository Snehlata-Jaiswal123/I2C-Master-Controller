
module clock_divider #(
    parameter CLK_FREQ_HZ = 50000000,
    parameter I2C_FREQ_HZ = 100000
)(
    input wire clk,
    input wire rst_n,
    output reg scl_clk
);
    wire tick;
    
    reg scl_clk_d;
    // Calculate input clock cycles per half period
    localparam integer HALF_PERIOD =
        CLK_FREQ_HZ / (2 * I2C_FREQ_HZ);

    // 32-bit counter
    reg [31:0] count;

    // Clock divider logic
    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            count   <= 0;
            scl_clk <= 0;
        end

        else begin

            if (count == HALF_PERIOD - 1) begin
                count   <= 0;
                scl_clk <= ~scl_clk;
            end

            else begin
                count <= count + 1;
            end

        end
    end

endmodule


