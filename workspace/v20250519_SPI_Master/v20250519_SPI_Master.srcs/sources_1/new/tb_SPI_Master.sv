`timescale 1ns / 1ps


module tb_SPI_Master ();

    logic       clk;
    logic       rst;
    logic       start;
    logic       cpol;
    logic       cpha;
    logic [7:0] tx_data;
    logic [7:0] rx_data;
    logic       done;
    logic       ready;
    logic       sclk;
    logic       mosi;
    logic       miso;

    assign miso = mosi; // 루프화화

    SPI_Master DUT (.*);

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst = 1;
        #10 rst = 0;

        repeat (3) @(posedge clk);

        @(posedge clk);
        tx_data = 8'haa; start = 1; cpol = 0; cpha = 0;
        @(posedge clk);
        start = 0;
        wait (done == 1);
        @(posedge clk);

        @(posedge clk);
        tx_data = 8'h55; start = 1; cpol = 0; cpha = 1;
        @(posedge clk);
        start = 0;
        wait (done == 1);
        @(posedge clk);

        #200 $finish;
    end
endmodule
