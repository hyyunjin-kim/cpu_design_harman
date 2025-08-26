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
    output logic [2:0] alu_op,

    input logic iLe10
    );
    
    //localparam S0 = 0, S1 = 1, S2 = 2, S3 = 3, S4 = 4, S5 = 5;
    typedef enum {S0, S1, S2, S3, S4, S5, S6, S7, S8, S9, S10, S11, S12, S13, S14, S15, S16, S17, S18} state_e;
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
        alu_op=1;
        case (state)
           S0 : begin  // R1 = 1
                RFSrcMuxSel=1;
                readAddr1=3'b000;
                readAddr2=3'b000;
                writeAddr=3'b001;
                writeEn=1'b1;
                outBuf=0;
                alu_op=3'bx;

                next = S1;
           end
            S1 : begin  // R2 = 0
                RFSrcMuxSel=0;
                readAddr1=3'b000;
                readAddr2=3'b000;
                writeAddr=3'b010;
                writeEn=1'b1;
                outBuf=0;
                alu_op=3'b000;

                 next = S2;
           end
            S2 : begin  // R3 = 0
                RFSrcMuxSel=0;
                readAddr1=3'b000;
                readAddr2=3'b000;
                writeAddr=3'b011;
                writeEn=1'b1;
                outBuf=0;
                alu_op=3'b000;

                 next = S3;
           end
            S3 : begin  // R4 = R1 + R1 = 2
                RFSrcMuxSel=0;
                readAddr1=3'b001;
                readAddr2=3'b001;
                writeAddr=3'b100;
                writeEn=1;
                outBuf=0;
                alu_op=3'b000;

                next = S4;
           end
            S4 : begin  // outport = R4
                RFSrcMuxSel=0;
                readAddr1=3'b000;
                readAddr2=3'b100;
                writeAddr=3'b000;
                writeEn=0;
                outBuf=1;
                alu_op=3'bx;

                next = S5;
           end
            S5 : begin  //  R5 = R4 + R4 = 4
                RFSrcMuxSel=1'b0;
                readAddr1=3'b100;
                readAddr2=3'b100;
                writeAddr=3'b101;
                writeEn=1'b1;
                outBuf=0;
                alu_op=3'b000;

                next = S6;
           end
            S6 : begin  // outport = R5
                RFSrcMuxSel=1'b0;
                readAddr1=3'b000;
                readAddr2=3'b101;
                writeAddr=3'b000;
                writeEn=1'b0;
                outBuf=1;
                alu_op=3'bx;

                next = S7;
           end
            S7 : begin  //  R6 = R5 - R1 = 3
                RFSrcMuxSel=1'b0;
                readAddr1=3'b101;
                readAddr2=3'b001;
                writeAddr=3'b110;
                writeEn=1'b1;
                outBuf=0;
                alu_op=3'b001;

                next = S8;
           end
            S8 : begin   //  outport = R6
                RFSrcMuxSel=1'b0;
                readAddr1=3'b000;
                readAddr2=3'b110;
                writeAddr=3'b000;
                writeEn=1'b0;
                outBuf=1;

                next = S9;
           end
            S9 : begin  //  R2 = R6 and R4
                RFSrcMuxSel=1'b0;
                readAddr1=3'b110;
                readAddr2=3'b100;
                writeAddr=3'b010;
                writeEn=1'b1;
                outBuf=0;
                alu_op=3'b010;

                next = S10;
           end
            S10 : begin   //  outport = R2
                RFSrcMuxSel=1'b0;
                readAddr1=3'b000;
                readAddr2=3'b010;
                writeAddr=3'b000;
                writeEn=1'b0;
                outBuf=1;
                alu_op=3'b000;
                next = S11;
           end
            S11 : begin  //  R3 = R2 or R5
                RFSrcMuxSel=1'b0;
                readAddr1=3'b010;
                readAddr2=3'b101;
                writeAddr=3'b011;
                writeEn=1'b1;
                outBuf=0;
                alu_op=3'b011;

                next = S12;
           end
            S12 : begin   //  outport = R3
                RFSrcMuxSel=1'b0;
                readAddr1=3'b000;
                readAddr2=3'b011;
                writeAddr=3'b000;
                writeEn=1'b0;
                outBuf=1;

                next = S13;
           end
            S13 : begin  //  R7 = R3 xor R2
                RFSrcMuxSel=1'b0;
                readAddr1=3'b011;
                readAddr2=3'b010;
                writeAddr=3'b111;
                writeEn=1'b1;
                outBuf=0;
                alu_op=3'b100;

                next = S14;
           end
            S14 : begin   //  outport = R7
                RFSrcMuxSel=1'b0;
                readAddr1=3'b000;
                readAddr2=3'b111;
                writeAddr=3'b000;
                writeEn=1'b0;
                outBuf=1;

                next = S15;
           end
            S15 : begin  //  R4 = not R7
                RFSrcMuxSel=1'b0;
                readAddr1=3'b111;
                readAddr2=3'b000;
                writeAddr=3'b100;
                writeEn=1'b1;
                outBuf=0;
                alu_op=3'b101;

                next = S16;
           end
            S16 : begin   //  outport = R4
                RFSrcMuxSel=1'b0;
                readAddr1=3'b000;
                readAddr2=3'b100;
                writeAddr=3'b000;
                writeEn=1'b0;
                outBuf=1;

                next = S17;
           end
            S17 : begin   //  if(R7>R4) goto S4
                RFSrcMuxSel=1'b0;
                readAddr1=3'b100;
                readAddr2=3'b111;
                writeAddr=3'b000;
                writeEn=1'b0;
                outBuf=0;

                if (iLe10) next = S5;
                else next = S18;
           end
            S18 : begin  //  halt
                RFSrcMuxSel=1'b0;
                readAddr1=3'b000;
                readAddr2=3'b000;
                writeAddr=3'b000;
                writeEn=1'b0;
                outBuf=0;
                alu_op=3'b000;

                next = S18;
           end
        endcase
    end
endmodule
