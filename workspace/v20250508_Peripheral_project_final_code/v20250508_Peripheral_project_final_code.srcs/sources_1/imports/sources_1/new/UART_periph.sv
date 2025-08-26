`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2025/05/08 16:53:00
// Design Name: 
// Module Name: UART_periph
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

// Additional Comments: uart.v 랑 fifo.sv 불러와야함.
module UART_periph(
    input  logic        PCLK,
    input  logic        PRESET,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic        PWRITE,
    input  logic [ 3:0] PADDR,
    input  logic [31:0] PWDATA,
    output logic [31:0] PRDATA,
    output logic        PREADY,
    //
    input  logic        rx,
    output logic        tx
);
    logic [1:0] FIFO_status;
    logic [7:0] TX_Data;
    logic [7:0] RX_Data;
    logic       wr;
    logic       rd;

    APB_SlaveIntf_UART U_APB_SlaveIntf_UART (.*);

    TOP_UART_ U_TOP_UART_ (
        .clk   (PCLK),
        .reset (PRESET),
        //tx
        .wr    (wr),
        .w_data(TX_Data),
        .tx    (tx),
        .full  (FIFO_status[1]),
        //rx
        .rx    (rx),
        .rd    (rd),
        .r_data(RX_Data),
        .empty (FIFO_status[0])
    );
endmodule

module APB_SlaveIntf_UART (
    input  logic        PCLK,
    input  logic        PRESET,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic        PWRITE,
    input  logic [ 3:0] PADDR,
    input  logic [31:0] PWDATA,
    output logic [31:0] PRDATA,
    output logic        PREADY,
    // intereface <-> FIFO
    input  logic [ 1:0] FIFO_status,  // {full,empty}
    output logic [ 7:0] TX_Data,
    input  logic [ 7:0] RX_Data,
    output logic        wr,
    output logic        rd
);
    logic [31:0] slv_reg[0:2];
    assign slv_reg[0][1:0] = FIFO_status;
    assign TX_Data         = slv_reg[1][7:0];
    assign slv_reg[2][7:0] = RX_Data;

    typedef enum logic [1:0] {
        IDLE   = 2'b00,
        ACCESS = 2'b01
    } e_state;
    e_state state, state_next;

    always_ff @(posedge PCLK, posedge PRESET) begin
        if (PRESET) begin
            state <= IDLE;
        end else begin
            state <= state_next;
        end
    end

    always_comb begin
        state_next = state;
        PREADY = 0;
        wr = 0;
        rd = 0;
        if (PRESET) begin
            //slv_reg[0] = 0;
            slv_reg[1] = 0;
            //slv_reg[2] = 0;
        end else begin
            case (state)
                IDLE: begin
                    if (PSEL && PENABLE) begin
                        state_next = ACCESS;
                    end
                end
                ACCESS: begin
                    state_next = IDLE;
                    PREADY = 1;
                    if (PWRITE) begin
                        case (PADDR[3:2])
                            2'b00: ;
                            2'b01: begin
                                slv_reg[1] = PWDATA;
                                wr = 1;
                            end
                            2'b10: ;
                        endcase
                    end else begin
                        case (PADDR[3:2])
                            2'b00: begin
                                PRDATA = slv_reg[0];
                            end
                            2'b01: begin
                                PRDATA = slv_reg[1];
                            end
                            2'b10: begin
                                PRDATA = slv_reg[2];
                                rd = 1;
                            end
                        endcase
                    end
                end
            endcase
        end
    end
endmodule
