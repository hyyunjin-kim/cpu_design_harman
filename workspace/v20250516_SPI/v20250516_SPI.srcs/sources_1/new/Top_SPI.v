`timescale 1ns / 1ps


module Top_SPI(
    input clk,
    input rst,
    input btn,
    input [13:0] switch,
    output [3:0] fndCom,
    output [7:0] fndFont
    );

    wire sclk, mosi, miso, cs;

    Top_master U_Top_master(
        .clk(clk),
        .rst(rst),
        .btn(btn),
        .switch(switch),
        .sclk(sclk),
        .mosi(mosi),
        .miso(miso),
        .cs(cs)
    );
    Top_slave U_Top_slave(
        .clk(clk),
        .rst(rst),
        .sclk(sclk),
        .mosi(mosi),
        .miso(miso),
        .cs(cs),
        .fndCom(fndCom),
        .fndFont(fndFont)
    );
endmodule
