module sync_fifo #(
    parameter DATA_WIDTH = 8,
    parameter DEPTH = 4
)(
    input wire clk,
    input wire rst_n,

    input wire wr_en,
    input wire rd_en,

    input wire [DATA_WIDTH-1:0] din,
    output reg [DATA_WIDTH-1:0] dout,

    output wire full,
    output wire empty
);

    // FIFO memory
    reg [DATA_WIDTH-1:0] memory [0:DEPTH-1];

    // Read and write pointers
    reg [1:0] wr_ptr;
    reg [1:0] rd_ptr;

    // Number of stored elements
    reg [2:0] count;

    // FIFO status
    assign full  = (count == DEPTH);
    assign empty = (count == 0);

    // FIFO operations
    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            wr_ptr <= 0;
            rd_ptr <= 0;
            count  <= 0;
            dout   <= 0;

        end

        else begin

            // Write operation
            if (wr_en && !full) begin

                memory[wr_ptr] <= din;
                wr_ptr <= wr_ptr + 1'b1;

            end

            // Read operation
            if (rd_en && !empty) begin

                dout <= memory[rd_ptr];
                rd_ptr <= rd_ptr + 1'b1;

            end

            // Update FIFO count
            case ({wr_en && !full, rd_en && !empty})

                2'b10: count <= count + 1'b1;

                2'b01: count <= count - 1'b1;

                default: count <= count;

            endcase

        end

    end

endmodule
