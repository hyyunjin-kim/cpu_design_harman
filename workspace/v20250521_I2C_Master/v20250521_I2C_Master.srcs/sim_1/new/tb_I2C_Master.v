`timescale 1ns / 1ps

module tb_I2C_Master;

    reg clk;
    reg rst;
    reg start;
    reg [7:0] tx_data;
    reg i2c_en;
    reg stop;
    wire tx_done;
    wire ready;
    wire SCL;
    wire SDA;

    wire [7:0] led;

    // // SDA wire와 풀업 시뮬레이션
    // tri SDA_line;
    // assign SDA = SDA_line;

    // pullup p1(SDA_line);

    // Master DUT
    I2C_Master master_inst (
        .clk(clk),
        .rst(rst),
        .tx_data(tx_data),
        .tx_done(tx_done),
        .ready(ready),
        .start(start),
        .i2c_en(i2c_en),
        .stop(stop),
        .SCL(SCL),
        .SDA(SDA_line)
    );

    // Slave DUT
    I2C_Slave slave_inst (
        .clk(clk),
        .rst(rst),
        .SCL(SCL),
        .SDA(SDA_line),
        .led(led)
    );

    // Clock generation: 10ns period (100 MHz)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Test sequence
    initial begin
        // 초기화
        rst = 1;
        start = 0;
        // i2c_en = 1;
        stop = 0;
        tx_data = 8'h00;

        #100;
        rst = 0;

        // Wait until ready
        // wait (ready == 1);

        // 1. 주소 전송: 7'h04 << 1 + 0 (write) = 0x08
        tx_data = 8'h08; // 0000100_0
        start = 1;
        stop = 0;

        #10;
        start = 0;

        wait (tx_done == 1);
        #10;

        // 2. 데이터 전송: 8'b10101010
        tx_data = 8'b10101010;
        start = 0;
        stop = 0;

        // wait (ready == 1);

        #10;
        start = 0;
        #10000;
        wait (tx_done == 1);
        stop = 1;
        #50;
        stop = 0;

        // 관찰용 지연
        #1000;

        $display("Received Data on Slave (LEDs): %b", led);

    end

endmodule
