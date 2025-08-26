`timescale 1ns / 1ps


module tb_SPI();
    reg clk;
    reg rst;
    reg btn;
    reg [13:0]switch;
    wire [3:0]fndCom;
    wire [7:0]fndFont;

    Top_SPI U_Top_SPI(
        .clk(clk),
        .rst(rst),
        .btn(btn),
        .switch(switch),
        .fndCom(fndCom),
        .fndFont(fndFont)
    );

    always #5 clk = ~clk;
    initial begin
        clk = 0;
        rst = 1;
        btn = 0;
        switch  = 14'h05B3; // LSB=0xB3, MSB=0x05 → 1459

        #20;
        rst = 0;
        #30;
        btn = 1;
        #10;
        btn = 0;

        #50000;
        $finish;
    end
endmodule
