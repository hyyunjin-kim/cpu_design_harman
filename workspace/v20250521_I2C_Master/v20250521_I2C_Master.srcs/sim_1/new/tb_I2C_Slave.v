`timescale 1ns / 1ps

module tb_I2C_Slave();

    reg clk;
    reg rst;
    reg SCL;
    wire SDA;
    wire led;

    I2C_Slave U_I2C_Slave(
        .clk(clk),
        .rst(rst),
        .SCL(SCL),
        .SDA(SDA),
        .led(led)
    );


    always #5 clk = ~clk;

    initial begin
        
    end

endmodule
