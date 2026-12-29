`timescale 1ns/1ps

module tb_sync_fifo;

    reg clk;
    reg rst_n;

    reg wr_en;
    reg rd_en;

    reg [7:0] din;
    wire [7:0] dout;

    wire full;
    wire empty;

    // FIFO instantiation
    sync_fifo DUT (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .din(din),
        .dout(dout),
        .full(full),
        .empty(empty)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Write task
    task fifo_write;
        input [7:0] data;
        begin
            @(negedge clk);
            din = data;
            wr_en = 1;

            @(negedge clk);
            wr_en = 0;

            $display("WRITE: Data = %h, Full = %b",
                     data, full);
        end
    endtask

    // Read task
    task fifo_read;
        begin
            @(negedge clk);
            rd_en = 1;

            @(posedge clk);
            #1;

            $display("READ: Data = %h, Empty = %b",
                     dout, empty);

            @(negedge clk);
            rd_en = 0;
        end
    endtask

    // Main test
    initial begin

        $dumpfile("sync_fifo.vcd");
        $dumpvars(0, tb_sync_fifo);

        rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        din = 0;

        // Reset
        #20;
        rst_n = 1;

        $display("Initial Empty = %b", empty);

        // Write four bytes
        fifo_write(8'hA1);
        fifo_write(8'hB2);
        fifo_write(8'hC3);
        fifo_write(8'hD4);

        // Check full condition
        #1;
        $display("FIFO FULL = %b", full);

        // Read four bytes
        fifo_read();
        fifo_read();
        fifo_read();
        fifo_read();

        // Check empty condition
        #1;
        $display("FIFO EMPTY = %b", empty);

        #20;
        $display("FIFO TEST COMPLETED");

        $finish;

    end

endmodule

