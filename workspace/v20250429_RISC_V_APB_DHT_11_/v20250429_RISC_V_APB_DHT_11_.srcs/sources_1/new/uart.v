`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: HARMAN SAMSUNG COMPANY
// Engineer: LEE HAN HEE
// 
// Create Date: 2025/03/13 15:50:30
// Design Name: UART
// Module Name: uart
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: I WANT TO GO HOME
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module baud_tick_gen (
    input  clk,
    input  reset,
    output baud_tick
);
    parameter BAUD_RATE = 9600 * 16;
    localparam BAUD_COUNT = 100_000_000 / BAUD_RATE;  //651 clk;
    reg [$clog2(BAUD_COUNT)-1:0] count_reg, count_next;
    reg tick_reg, tick_next;
    assign baud_tick = tick_reg;

    always @(posedge clk, posedge reset) begin
        if (reset) begin
            tick_reg  <= 0;
            count_reg <= 0;
        end else begin
            tick_reg  <= tick_next;
            count_reg <= count_next;
        end
    end

    always @(*) begin
        if (count_reg == BAUD_COUNT - 1) begin
            tick_next  = 1;
            count_next = 0;
        end else begin
            tick_next  = 0;
            count_next = count_reg + 1;
        end
    end

endmodule

module uart_tx (
    input clk,
    input reset,
    input tick,
    input start_trigger,
    input [7:0] data_in,
    output o_tx,
    output o_tx_done
);
    parameter IDLE = 3'b000, SEND = 3'b001, START = 3'b010, DATA = 3'b011, STOP = 3'b100;

    reg [2:0] state, next;
    reg tx_reg, tx_next;
    reg tx_done_reg, tx_done_next;
    reg [2:0] data_count_reg, data_count_next;
    reg [3:0] tick_count_reg, tick_count_next;
    reg [7:0] data_reg, data_next;

    assign o_tx = tx_reg;
    assign o_tx_done = tx_done_reg;
    always @(posedge clk, posedge reset) begin
        if (reset) begin
            state <= IDLE;
            tx_reg <= 1;
            tx_done_reg <= 0;
            data_count_reg <= 0;
            tick_count_reg <= 0;
            data_reg <= data_in;
        end else begin
            state <= next;
            tx_reg <= tx_next;
            tx_done_reg <= tx_done_next;
            data_count_reg <= data_count_next;
            tick_count_reg <= tick_count_next;
            data_reg <= data_next;
        end
    end

    always @(*) begin
        tx_done_next = 1;
        data_count_next = 0;
        tick_count_next = tick_count_reg;
        data_next = data_reg;
        case (state)
            IDLE: begin
                if (start_trigger) begin
                    next = START;
                    tx_next = 1;
                    tick_count_next = 0;
                    data_next = data_in;
                end else begin
                    next = IDLE;
                    tx_next = 1;
                    tx_done_next = 0;
                    tick_count_next = 0;
                    data_next = data_in;
                end
            end
            SEND: begin
                if (tick) begin
                    next = START;
                    tx_next = 1;
                    tick_count_next = 0;
                end else begin
                    next = SEND;
                    tx_next = 1;
                    tick_count_next = 0;
                end
            end
            START: begin
                if (tick) begin
                    if (tick_count_reg == 15) begin
                        next = DATA;
                        tx_next = 0;
                        tick_count_next = 0;
                    end else begin
                        next = START;
                        tx_next = 1;
                        tick_count_next = tick_count_reg + 1;
                    end
                end else begin
                    next = START;
                    tx_next = 1;
                    tick_count_next = tick_count_reg;
                end
            end
            DATA: begin
                if (tick) begin
                    if (tick_count_reg == 15) begin
                        if (data_count_reg == 7) begin
                            next = STOP;
                            tx_next = data_reg[7];
                            data_count_next = 0;
                            tick_count_next = 0;
                        end else begin
                            next = DATA;
                            tx_next = data_reg[data_count_reg];
                            data_count_next = data_count_reg + 1;
                            tick_count_next = 0;
                        end
                    end else begin
                        next = DATA;
                        tx_next = tx_reg;
                        data_count_next = data_count_reg;
                        tick_count_next = tick_count_reg + 1;
                    end
                end else begin
                    next = DATA;
                    tx_next = tx_reg;
                    data_count_next = data_count_reg;
                    tick_count_next = tick_count_reg;
                end
            end
            STOP: begin
                if (tick) begin
                    if (tick_count_reg == 15) begin
                        next = IDLE;
                        tx_next = 1;
                        tx_done_next = 0;
                        tick_count_next = 0;
                    end else begin
                        next = STOP;
                        tx_next = data_reg[7];
                        tick_count_next = tick_count_reg + 1;
                    end
                end else begin
                    next = STOP;
                    tx_next = data_reg[7];
                    tick_count_next = tick_count_reg;
                end
            end
            default: begin
                next = state;
                tx_next = tx_reg;
                data_count_next = 0;
            end
        endcase
    end
endmodule

module uart_rx (
    input        clk,
    input        reset,
    input        tick,
    input        rx,
    output       rx_done,
    output [7:0] rx_data
);
    localparam IDLE = 2'b00, START = 2'b01, DATA = 2'b10, STOP = 2'b11;

    reg [1:0] state, next;
    reg rx_done_reg, rx_done_next;
    reg [2:0] bit_count_reg, bit_count_next;
    reg [4:0] tick_count_reg, tick_count_next;  // rx tick max count 23.
    reg [7:0] rx_data_reg, rx_data_next;

    assign rx_done = rx_done_reg;
    assign rx_data = rx_data_reg;

    always @(posedge clk, posedge reset) begin
        if (reset) begin
            state <= IDLE;
            rx_done_reg <= 0;
            bit_count_reg <= 0;
            tick_count_reg <= 0;
            rx_data_reg <= 0;
        end else begin
            state <= next;
            rx_done_reg <= rx_done_next;
            bit_count_reg <= bit_count_next;
            tick_count_reg <= tick_count_next;
            rx_data_reg <= rx_data_next;
        end
    end

    always @(*) begin
        next = state;
        rx_done_next = 0;
        bit_count_next = bit_count_reg;
        tick_count_next = tick_count_reg;
        rx_data_next = rx_data_reg;
        case (state)
            IDLE: begin
                if (rx == 0) begin
                    next = START;
                    bit_count_next = 0;
                    tick_count_next = 0;
                    rx_data_next = rx_data_reg;  // rx_data_next = 0
                    rx_done_next = 0;
                end else begin
                    next = IDLE;
                    bit_count_next = bit_count_reg;
                    tick_count_next = tick_count_reg;
                    rx_data_next = rx_data_reg;
                    rx_done_next = 0;
                end
            end
            START: begin
                if (tick) begin
                    if (tick_count_reg == 7) begin
                        next = DATA;
                        bit_count_next = 0;
                        tick_count_next = 0;
                        rx_data_next = rx_data_reg;  // rx_data_next = 0
                    end else begin
                        next = START;
                        bit_count_next = bit_count_reg;
                        tick_count_next = tick_count_reg + 1;
                        rx_data_next = rx_data_reg;
                    end
                end
            end
            DATA: begin
                if (tick) begin
                    if (tick_count_reg == 15) begin
                        if (bit_count_reg == 7) begin
                            next = STOP;
                            bit_count_next = 0;
                            tick_count_next = 0;
                            rx_data_next = rx_data_reg;
                        end else begin
                            next = DATA;
                            bit_count_next = bit_count_reg + 1;
                            tick_count_next = 0;
                            rx_data_next[bit_count_reg] = rx;
                        end
                    end else begin
                        next = DATA;
                        bit_count_next = bit_count_reg;
                        tick_count_next = tick_count_reg + 1;
                        rx_data_next = rx_data_reg;
                    end
                end
            end
            STOP: begin
                if (tick) begin
                    if (tick_count_reg == 23) begin
                        next = IDLE;
                        bit_count_next = 0;
                        tick_count_next = 0;
                        rx_data_next = rx_data_reg;
                        rx_done_next = 1;
                    end else begin
                        next = STOP;
                        bit_count_next = bit_count_reg;
                        tick_count_next = tick_count_reg + 1;
                        rx_data_next = rx_data_reg;
                        rx_done_next = 0;
                    end
                end
            end
            default: begin
                next = IDLE;
                bit_count_next = 0;
                tick_count_next = 0;
                rx_data_next = rx_data_reg;
            end
        endcase
    end

endmodule

module TOP_UART_LOOPBACK (
    input  clk,
    input  reset,
    //tx
    output tx,
    //rx
    input  rx
);

    wire w_tick;
    wire fifo_tx_empty;
    wire tx_done;
    wire fifo_rx_empty;
    wire fifo_tx_full;
    wire [7:0] fifo_rx_data;
    wire [7:0] fifo_tx_data;
    wire rx_done;
    wire [7:0] rx_data;

    baud_tick_gen U_Baud_Tick_Gen (
        .clk(clk),
        .reset(reset),
        .baud_tick(w_tick)
    );
    uart_tx U_UART_TX (
        .clk(clk),
        .reset(reset),
        .tick(w_tick),
        .start_trigger(!fifo_tx_empty),
        .data_in(fifo_tx_data),
        .o_tx(tx),
        .o_tx_done(tx_done)
    );

    FIFO U_FIFO_tx (
        .clk(clk),
        .rst(reset),
        .wdata(fifo_rx_data),
        .wr(!fifo_rx_empty),
        .rd(!tx_done),
        .full(fifo_tx_full),
        .empty(fifo_tx_empty),
        .rdata(fifo_tx_data)
    );

    FIFO U_FIFO_rx (
        .clk(clk),
        .rst(reset),
        .wdata(rx_data),
        .wr(rx_done),
        .rd(!fifo_tx_full),
        .full(),
        .empty(fifo_rx_empty),
        .rdata(fifo_rx_data)
    );

    uart_rx U_UART_RX (
        .clk(clk),
        .reset(reset),
        .tick(w_tick),
        .rx(rx),
        .rx_done(rx_done),
        .rx_data(rx_data)
    );

endmodule

module TOP_UART_(
    input clk,
    input reset,
    //tx
    input wr,
    input [7:0] w_data,
    output tx,
    output full,
    //rx
    input rx,
    input rd,
    output [7:0] r_data,
    output empty
);

    wire w_tick;
    wire fifo_tx_empty;
    wire tx_done;
    wire fifo_rx_empty;
    wire fifo_tx_full;
    wire [7:0] fifo_rx_data;
    wire [7:0] fifo_tx_data;
    wire rx_done;
    wire [7:0] rx_data;

    baud_tick_gen U_Baud_Tick_Gen (
        .clk(clk),
        .reset(reset),
        .baud_tick(w_tick)
    );
    uart_tx U_UART_TX (
        .clk(clk),
        .reset(reset),
        .tick(w_tick),
        .start_trigger(!fifo_tx_empty),
        .data_in(fifo_tx_data),
        .o_tx(tx),
        .o_tx_done(tx_done)
    );

    FIFO U_FIFO_tx (
        .clk(clk),
        .rst(reset),
        .wdata(w_data),
        .wr(wr),
        .rd(!tx_done),
        .full(full),
        .empty(fifo_tx_empty),
        .rdata(fifo_tx_data)
    );

    FIFO U_FIFO_rx (
        .clk(clk),
        .rst(reset),
        .wdata(rx_data),
        .wr(rx_done),
        .rd(rd),
        .full(),
        .empty(empty),
        .rdata(r_data)
    );

    uart_rx U_UART_RX (
        .clk(clk),
        .reset(reset),
        .tick(w_tick),
        .rx(rx),
        .rx_done(rx_done),
        .rx_data(rx_data)
    );

endmodule

