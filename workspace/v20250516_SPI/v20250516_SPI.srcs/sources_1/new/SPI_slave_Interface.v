`timescale 1ns / 1ps

module Top_slave (
    input clk,
    input rst,
    input sclk,
    input mosi,
    output miso,
    input cs,
    output [ 3:0] fndCom,
    output [ 7:0] fndFont
);

    wire [7:0] data;
    wire [13:0] fnd_data;
    wire done;

    SPI_slave_Interface U_SPI_slave_Interface(
        .clk(clk),
        .rst(rst),
        .sclk(sclk),
        .mosi(mosi),
        .cs(cs),
        .miso(miso),
        .data(data),
        .done(done)
    );
    SPI_slave_FSM U_SPI_slave_FSM(
        .clk(clk),
        .rst(rst),
        .data(data),
        .done(done),
        .cs(cs),
        .fnd_data(fnd_data)
    );
    fndController U_fndController(
        .clk(clk),
        .reset(rst),
        .fndData(fnd_data),
        .fndCom(fndCom),
        .fndFont(fndFont)
    );
endmodule


module SPI_slave_Interface(
    input clk,
    input rst,
    input sclk,
    input mosi,
    input cs,
    output miso,
    output [7:0] data,
    output done
    );

    parameter IDLE = 1, CP0 = 2, CP1 = 3;

    reg [1:0] state, next;
    reg [7:0] data_reg, data_next;
    reg done_reg, done_next;
    reg [2:0] bit_counter_reg, bit_counter_next;
    reg sclk_prev;


    assign data = data_reg;
    assign done = done_reg;
    assign sclk_rising = sclk && ~sclk_prev;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= IDLE;
            bit_counter_reg <= 0;
            data_reg <= 0;
            done_reg <= 0;
            sclk_prev <=0;
        end else begin
            state <= next;
            bit_counter_reg <= bit_counter_next;
            data_reg <= data_next;
            done_reg <= done_next;
            sclk_prev <= sclk;
        end
    end

    always @(*) begin
        next = state;
        bit_counter_next = bit_counter_reg;
        data_next = data_reg;
        done_next = done_reg;
        case (state)
            IDLE: begin
                done_next = 0;
                if(!cs && !sclk) begin
                    next = CP0;
                end
            end
            CP0: begin
                if(sclk_rising) begin
                    data_next = {data_reg[6:0], mosi};
                    next = CP1;
                end
            end
            CP1: begin
                if(!sclk_rising) begin
                    if(bit_counter_reg == 7) begin
                        done_next = 1'b1;
                        next = IDLE;
                        bit_counter_next = 0;
                    end else begin
                        bit_counter_next = bit_counter_reg + 1;
                        next = CP0;
                    end
                end
            end
        endcase
    end
endmodule