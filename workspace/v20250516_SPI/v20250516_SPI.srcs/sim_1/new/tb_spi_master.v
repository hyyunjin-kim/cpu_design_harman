`timescale 1ns / 1ps


module tb_spi_master();
    // global signals
    reg  clk;
    reg  rst;
    // internal signals
    reg  start;
    reg  [7:0] tx_data;
    wire [7:0] rx_data;
    wire done;
    wire ready;
    // external signals
    wire sclk;
    reg  miso;
    wire mosi;
    wire cs;

    SPI_master DUT(
    // global signals
    .clk(clk),
    .rst(rst),
    // internal signals
    .start(start),
    .tx_data(tx_data),
    .rx_data(rx_data),
    .done(done),
    .ready(ready),
    // external signals
    .sclk(sclk),
    .miso(miso),
    .mosi(mosi),
    .cs(cs)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst = 1;
        start = 0;
        miso = 0;
        tx_data = 8'b10101110;

        #30 rst = 0;
        #10 start = 1;
        #10 start = 0;
    end
endmodule
