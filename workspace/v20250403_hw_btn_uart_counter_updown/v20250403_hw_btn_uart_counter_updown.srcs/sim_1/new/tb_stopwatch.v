`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2025/04/03 21:42:51
// Design Name: 
// Module Name: tb_stopwatch
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module tb_stopwatch ();

    reg clk; 
    reg reset;
    reg en;
    reg clear;
    wire [13:0] time_data;
    wire [3:0] st_dot_data;



    stopwatch ddt (
        .clk(clk),
        .reset(reset),
        .en(en),
        .clear(clear),
        .time_data(time_data),
        .st_dot_data(st_dot_data)
    );

    always #1 clk=~clk;

    initial begin
        en=0;
        clk=0;
        reset=1;
        clear=0;
        #10;
        reset =0;
        #10;
        en=1;

    end
endmodule
