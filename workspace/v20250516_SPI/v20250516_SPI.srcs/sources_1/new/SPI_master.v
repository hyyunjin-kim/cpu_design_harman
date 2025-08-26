`timescale 1ns / 1ps

module Top_master (
    input clk,
    input rst,
    input btn,
    input [13:0] switch,
    output sclk,
    output mosi,
    input miso,
    output cs
);
    //wire btn_start;
    wire [7:0] tx_data, rx_data;
    wire done, ready;

    master U_master (
        .clk(clk),
        .rst(rst),
        .btn(btn),
        .switch(switch),
        .start(start),
        .tx_data(tx_data),
        .rx_data(rx_data),
        .done(done),
        .ready(ready)
    );
    SPI_master U_SPI_master (
        .clk(clk),
        .rst(rst),
        .start(start),
        .tx_data(tx_data),
        .rx_data(rx_data),
        .done(done),
        .ready(ready),
        .sclk(sclk),
        .miso(miso),
        .mosi(mosi),
        .cs(cs)
    );
    // btn_debounce U_btn_debounce(
    //     .clk(clk),
    //     .reset(rst),
    //     .i_btn(btn),
    //     .o_btn(btn_start)
    // );
endmodule

module master (
    // global signals
    input         clk,
    input         rst,
    // external signals
    input         btn,
    input  [13:0] switch,
    // internal signals
    output        start,
    output [ 7:0] tx_data,
    input  [ 7:0] rx_data,
    input         done,
    input         ready
);
    parameter IDLE = 1, LBIT = 2, HBIT = 3;

    reg [1:0] state, next;
    reg start_reg, start_next;
    reg [7:0] tx_data_reg, tx_data_next;

    assign tx_data = tx_data_reg;
    assign start   = start_reg;

    always @(posedge clk, posedge rst) begin
        if (rst) begin
            state <= IDLE;
            tx_data_reg <= 8'b0;
            start_reg <= 0;
        end else begin
            state <= next;
            tx_data_reg <= tx_data_next;
            start_reg <= start_next;
        end
    end

    always @(*) begin
        next = state;
        tx_data_next = tx_data_reg;
        start_next = start_reg;
        case (state)
            IDLE: begin
                if (btn) begin
                    next = LBIT;
                    tx_data_next = switch[7:0];
                    start_next = 1;
                end
            end
            LBIT: begin
                start_next = 0;
                if (done) begin
                    next = HBIT;
                    tx_data_next = {2'b0, switch[13:8]};
                    start_next = 1;
                end
            end
            HBIT: begin
                start_next = 0;
                if (done) begin
                    next = IDLE;
                    tx_data_next = 8'b0;
                end
            end
        endcase
    end
endmodule

module SPI_master (
    // global signals
    input clk,
    input rst,
    // internal signals
    input start,
    input [7:0] tx_data,
    output [7:0] rx_data,
    output done,
    output ready,
    // external signals
    output sclk,
    input miso,
    output mosi,
    output cs
);
    parameter IDLE = 1, CP0 = 2, CP1 = 3;
    reg [1:0] state, next;
    reg [7:0] temp_tx_data_reg, temp_tx_data_next;
    reg [5:0] sclk_counter_reg, sclk_counter_next;  // 0~49
    reg [2:0] bit_counter_reg, bit_counter_next;  // 0~7
    //reg mosi_reg, mosi_next;
    reg sclk_reg, sclk_next;
    reg cs_reg, cs_next;
    reg done_reg, done_next;
    reg ready_reg, ready_next;
    reg [7:0] rx_data_reg, rx_data_next;

    //assign mosi = mosi_reg;
    assign sclk = sclk_reg;
    assign cs = cs_reg;
    assign done = done_reg;
    assign ready = ready_reg;
    assign mosi = (cs_reg) ? 1'b1 : temp_tx_data_reg[7];
    assign rx_data = rx_data_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= IDLE;
            temp_tx_data_reg <= 8'b0;
            sclk_counter_reg <= 6'b0;
            bit_counter_reg <= 3'b0;
            sclk_reg <= 0;
            cs_reg <= 0;
            done_reg <= 0;
            ready_reg <= 0;
            rx_data_reg <= 0;
        end else begin
            state <= next;
            temp_tx_data_reg <= temp_tx_data_next;
            sclk_counter_reg <= sclk_counter_next;
            bit_counter_reg <= bit_counter_next;
            sclk_reg <= sclk_next;
            cs_reg <= cs_next;
            done_reg <= done_next;
            ready_reg <= ready_next;
            rx_data_reg <= rx_data_next;
        end
    end

    always @(*) begin
        next = state;
        temp_tx_data_next = temp_tx_data_reg;
        sclk_counter_next = sclk_counter_reg;
        bit_counter_next = bit_counter_reg;
        sclk_next = sclk_reg;
        cs_next = cs_reg;
        done_next = done_reg;
        ready_next = ready_reg;
        rx_data_next = rx_data_reg;
        case (state)
            IDLE: begin
                temp_tx_data_next = 8'bz;
                done_next = 0;
                ready_next = 1;
                cs_next = 1;
                if (start == 1) begin
                    next = CP0;
                    temp_tx_data_next = tx_data;
                    cs_next = 0;
                    ready_next = 0;
                    sclk_counter_next = 0;
                    sclk_next = 0;
                end
            end
            CP0: begin
                sclk_next = 0;
                if (sclk_counter_reg == 49) begin
                    rx_data_next = {rx_data_reg[6:0], miso};
                    cs_next = 0;
                    ready_next = 0;
                    sclk_counter_next = 0;
                    next = CP1;
                    
                end else begin
                    sclk_counter_next = sclk_counter_reg + 1;
                end
            end
            CP1: begin
                sclk_next = 1;
                if (sclk_counter_reg == 49) begin
                    sclk_counter_next=0;
                    if (bit_counter_reg == 7) begin
                        done_next = 1;
                        next = IDLE;
                        bit_counter_next = 0;
                    end else begin
                        temp_tx_data_next = {temp_tx_data_reg[6:0], 1'b0};
                        bit_counter_next = bit_counter_reg + 1;
                        next = CP0;
                    end
                end else begin
                    sclk_counter_next = sclk_counter_reg + 1;
                end
            end
        endcase
    end
endmodule

