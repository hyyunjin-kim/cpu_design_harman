`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2025/04/25 11:35:16
// Design Name: 
// Module Name: fifo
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


module FIFO (
    input        clk,
    input        rst,
    input  [7:0] wdata,
    input        wr,
    input        rd,
    output       full,
    output       empty,
    output [7:0] rdata
);

    wire [3:0] w_raddr, w_waddr;
    wire w_wr;
    assign w_wr = wr & !full;
    register_file U_register_file (
        .clk(clk),
        .waddr(w_waddr),
        .wdata(wdata),
        .wr(w_wr),
        .raddr(w_raddr),
        .rdata(rdata)
    );

    fifo_contorl_unit U_fifo_control_unit (
        .clk(clk),
        .rst(rst),
        .waddr(w_waddr),
        .wr(wr),
        .rd(rd),
        .raddr(w_raddr),
        .full(full),
        .empty(empty)
    );

endmodule

module register_file (
    input clk,
    input [3:0] waddr,
    input [7:0] wdata,
    input wr,
    input [3:0] raddr,
    output [7:0] rdata
);

    reg [7:0] mem[0:15];
    // write
    always @(posedge clk) begin
        if (wr) begin
            mem[waddr] <= wdata;
        end
    end
    wire [3:0] w_raddr;
    // assign w_raddr = raddr +15;  //
    assign rdata = mem[raddr]; //
endmodule

module fifo_contorl_unit (
    input clk,
    input rst,
    input wr,
    input rd,
    output [3:0] waddr,
    output [3:0] raddr,
    output full,
    output empty
);

    reg full_reg, full_next, empty_reg, empty_next;
    reg [3:0] w_ptr_reg, w_ptr_next, r_ptr_reg, r_ptr_next;
    assign full  = full_reg;
    assign empty = empty_reg;
    assign waddr = w_ptr_reg;
    assign raddr = r_ptr_reg;

    always @(posedge clk, posedge rst) begin
        if (rst) begin
            full_reg  <= 0;
            empty_reg <= 1;
            r_ptr_reg <= 0;
            w_ptr_reg <= 0;
        end else begin
            full_reg  <= full_next;
            empty_reg <= empty_next;
            r_ptr_reg <= r_ptr_next;
            w_ptr_reg <= w_ptr_next;
        end
    end

    always @(*) begin
        full_next  = full_reg;
        empty_next = empty_reg;
        r_ptr_next = r_ptr_reg;
        w_ptr_next = w_ptr_reg;
        case ({
            wr, rd
        })
            2'b01: begin
                if (!empty_reg) begin
                    r_ptr_next = r_ptr_reg + 1;
                    if (r_ptr_next == w_ptr_reg) begin
                        empty_next = 1;
                        full_next = 0; //
                    end else begin
                        empty_next = 0;
                        full_next = 0; //
                    end
                end
            end
            2'b10: begin
                if (!full_reg) begin
                    w_ptr_next = w_ptr_reg + 1;
                    if (r_ptr_reg == w_ptr_next) begin
                        full_next = 1;
                        empty_next = 0; //
                    end else begin
                        full_next = 0;
                        empty_next = 0; //
                    end
                end
            end
            2'b11: begin
                if (empty_reg) begin
                    w_ptr_next = w_ptr_reg + 1;
                    empty_next = 0;
                end else if (full_reg) begin
                    r_ptr_next = r_ptr_reg + 1;
                    full_next  = 0;
                end else begin
                    r_ptr_next = r_ptr_reg + 1;
                    w_ptr_next = w_ptr_reg + 1;
                end
            end
            default: begin
                full_next  = full_reg;
                empty_next = empty_reg;
                r_ptr_next = r_ptr_reg;
                w_ptr_next = w_ptr_reg;
            end
        endcase
    end

endmodule
