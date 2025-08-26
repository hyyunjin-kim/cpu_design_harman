`timescale 1ns / 1ps


module tb_AXI4_Lite_GPIO();
    // Global Signals
    logic        ACLK;
    logic        ARESETn;
    // WRITE Transaction, AW Channel
    logic [ 3:0] AWADDR;
    logic        AWVALID;
    logic        AWREADY;
    // WRITE Transaction, W Channel
    logic [31:0] WDATA;
    logic        WVALID;
    logic        WREADY;
    // WRITE Transaction, B Channel
    logic [ 1:0] BRESP;
    logic        BVALID;
    logic        BREADY;
    // READ Transaction, AR Channel
    logic [ 3:0] ARADDR;
    logic        ARVALID;
    logic        ARREADY;
    // READ Transaction, R Channel
    logic [31:0] RDATA;
    logic        RVALID;
    logic        RREADY;
    logic [ 1:0] RRESP;
    // external signals
    wire [7:0] io_port;

    AXI4_Lite_GPIO dut(
        .*
    );

    always #5 ACLK = ~ACLK;

    initial begin
        ACLK = 0; ARESETn = 0;
        #10 ARESETn = 1; // negedge rst
        @(posedge ACLK);
        #1; AWADDR = 0; AWVALID = 1; WDATA = 8'hff; WVALID = 1; BREADY = 1;
        wait(WVALID && WREADY); AWVALID = 0; WVALID =0;
        wait(BVALID == 1);
        @(posedge ACLK);
        @(posedge ACLK);
        #50 $finish;
    end
endmodule
