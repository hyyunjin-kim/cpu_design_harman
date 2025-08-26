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
    logic       ss;

    SPI_Master Dut(.*);
    SPI_Slave DUT_slave (.*);

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst = 1;
        #10 rst = 0;

        repeat (3) @(posedge clk);

        // address byte
        ss = 1;
        @(posedge clk);  // write mode
        tx_data = 8'b10000000; start = 1; cpol = 0; cpha = 0; 
        ss = 0;
        @(posedge clk);
        start = 0;
        wait (done == 1);
        @(posedge clk);
        // write data byte on 0x00 address
        @(posedge clk);
        tx_data = 8'h10; start = 1; cpol = 0; cpha = 0;
        ss = 0;
        @(posedge clk);
        start = 0;
        wait (done == 1);
        @(posedge clk);
        // write data byte on 0x01 address
        @(posedge clk);
        tx_data = 8'h20; start = 1; cpol = 0; cpha = 0;
        ss = 0;
        @(posedge clk);
        start = 0;
        wait (done == 1);
        @(posedge clk);
        // write data byte on 0x02 address
        @(posedge clk);
        tx_data = 8'h30; start = 1; cpol = 0; cpha = 0;
        ss = 0;
        @(posedge clk);
        start = 0;
        wait (done == 1);
        @(posedge clk);
        // write data byte on 0x03 address
        @(posedge clk);
        tx_data = 8'h40; start = 1; cpol = 0; cpha = 0;
        ss = 0;
        @(posedge clk);
        start = 0;
        wait (done == 1);
        @(posedge clk);

        ss = 1; // 선택해제

        repeat(5) @(posedge clk);
        ss = 0;
        @(posedge clk);
        tx_data = 8'b00000000; start = 1; cpol = 0; cpha = 0;
        @(posedge clk);
        start = 0;
        wait (done == 1);
        @(posedge clk);
        wait (done == 1);
        @(posedge clk);
        wait (done == 1);
        @(posedge clk);
        wait (done == 1);
        @(posedge clk);
        wait (done == 1);
        @(posedge clk);

        ss = 1;
        #200 $finish;
    end
endmodule
