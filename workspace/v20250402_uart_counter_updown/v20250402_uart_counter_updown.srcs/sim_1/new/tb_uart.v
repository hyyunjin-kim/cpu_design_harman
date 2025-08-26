`timescale 1ns / 1ps


module tb_uart();
     reg clk;
     reg rst;
     // tx side port
     reg tx_start;
     reg [7:0] tx_data;
     wire tx_busy;
     wire tx_done;
     wire tx;
     // rx side port
     wire [7:0] rx_data;
     wire rx_done;
     reg rx;

    uart UDT(
     .clk(clk),
     .rst(rst),
     // tx side port
     .tx_start(tx_start),
     .tx_data(tx_data),
     .tx_busy(tx_busy),
     .tx_done(tx_done),
     .tx(tx),
     // rx side port
     .rx_data(rx_data),
     .rx_done(rx_done),
     .rx(tx)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0; rst=1;
        #10 rst =0;
        @(posedge clk);
        #1 tx_data = 8'b11001010; tx_start = 1;
        @(posedge clk);
        #1 tx_start = 0;
        @(posedge rx_done);
        #20;
        $finish;
    end
endmodule
