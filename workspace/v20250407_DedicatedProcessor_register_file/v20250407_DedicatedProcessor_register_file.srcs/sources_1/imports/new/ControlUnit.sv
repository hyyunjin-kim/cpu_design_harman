`timescale 1ns / 1ps



module ControlUnit(
    input logic clk,
    input logic reset,

    output logic RFSrcMuxSel,
    output logic [2:0] readAddr1, // i
    output logic [2:0] readAddr2, // sum
    output logic [2:0] writeAddr,
    output logic writeEn,
    output logic outBuf,

    input logic iLe10
    );
    
    //localparam S0 = 0, S1 = 1, S2 = 2, S3 = 3, S4 = 4, S5 = 5;
    typedef enum {S0, S1, S2, S3, S4, S5, S6, S7} state_e;
    state_e state, next;

    always_ff @( posedge clk, posedge reset ) begin : blockName
        if (reset) state <= S0;
        else state <= next;
    end

    always_comb begin
        next = state;
        RFSrcMuxSel=1;  // latch 방지용
        readAddr1=3'b000;
        readAddr2=3'b000;
        writeAddr=3'b000;
        writeEn=0;
        outBuf=0;
        case (state)
           S0 : begin
                RFSrcMuxSel=0;
                readAddr1=3'b000;
                readAddr2=3'b000;
                writeAddr=3'b001;
                writeEn=1'b1;
                outBuf=0;

                next = S1;
           end
            S1 : begin
                RFSrcMuxSel=0;
                readAddr1=3'b000;
                readAddr2=3'b000;
                writeAddr=3'b010;
                writeEn=1'b1;
                outBuf=0;

                 next = S2;
           end
            S2 : begin
                RFSrcMuxSel=1;
                readAddr1=3'bx;
                readAddr2=3'bx;
                writeAddr=3'b011;
                writeEn=1;
                outBuf=0;

                next = S3;
           end
            S3 : begin
                RFSrcMuxSel=1'bx;
                readAddr1=3'b001;
                readAddr2=3'bx;
                writeAddr=3'bx;
                writeEn=0;
                outBuf=0;
                if (iLe10) next = S4;
                else next = S7;
           end
            S4 : begin
                RFSrcMuxSel=1'b0;
                readAddr1=3'b001;
                readAddr2=3'b010;
                writeAddr=3'b010;
                writeEn=1'b1;
                outBuf=0;

                next = S5;
           end
            S5 : begin
                RFSrcMuxSel=1'b0;
                readAddr1=3'b001;
                readAddr2=3'b011;
                writeAddr=3'b001;
                writeEn=1'b1;
                outBuf=0;

                next = S6;
           end
            S6 : begin
                RFSrcMuxSel=1'bx;
                readAddr1=3'bx;
                readAddr2=3'b010;
                writeAddr=3'bx;
                writeEn=1'b0;
                outBuf=1;

                next = S3;
           end
            S7 : begin   // halt
                RFSrcMuxSel=1'bx;
                readAddr1=3'bx;
                readAddr2=3'bx;
                writeAddr=3'bx;
                writeEn=1'b0;
                outBuf=0;

                next = S7;
           end
        endcase
    end
endmodule
