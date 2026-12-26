`timescale 1ns/1ps

module smoke_tb;

reg a, b;
wire y;

smoke uut (
    .a(a),
    .b(b),
    .y(y)
);

initial begin

    $dumpfile("simulation/smoke.vcd");
    $dumpvars(0, smoke_tb);

    a=0; b=0;
    #10;
    if(y !== 0) $fatal(1,"Test 1 failed");

    a=0; b=1;
    #10;
    if(y !== 1) $fatal(1,"Test 2 failed");

    a=1; b=0;
    #10;
    if(y !== 1) $fatal(1,"Test 3 failed");

    a=1; b=1;
    #10;
    if(y !== 0) $fatal(1,"Test 4 failed");

    $display("ALL SMOKE TESTS PASSED!");
    $finish;

end

endmodule
