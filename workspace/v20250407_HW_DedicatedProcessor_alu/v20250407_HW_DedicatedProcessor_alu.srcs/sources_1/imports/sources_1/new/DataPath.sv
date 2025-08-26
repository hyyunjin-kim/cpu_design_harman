`timescale 1ns / 1ps



module DataPath (
    input  logic       clk,
    input  logic       reset,
    output logic [7:0] outPort,

    input  logic       RFSrcMuxSel,
    input  logic [2:0] readAddr1,
    input  logic [2:0] readAddr2,
    input  logic [2:0] writeAddr,
    input  logic       writeEn,
    input  logic       outBuf,
    input  logic [2:0] alu_op,

    output logic       iLe10
);

    logic [7:0] wData, rData1, rData2, AddrValue;

    RegFile U_RegFile(
    .clk(clk),
    .readAddr1(readAddr1),
    .readAddr2(readAddr2),
    .writeAddr(writeAddr),
    .writeEn(writeEn),
    .wData(wData),
    .rData1(rData1),
    .rData2(rData2)
    );
    // adder U_adder(
    // .a(rData1),  // i
    // .b(rData2),  // sum
    // .sum(AddrValue)
    // );
    ALU_six U_ALU_six(
    .a(rData1),
    .b(rData2),
    .alu_Op(alu_op),
    .alu_value(AddrValue)
    );
    comparator U_comparator(
    .a(rData1),
    .b(rData2),
    .le(iLe10)
    );
    mux_2x1 U_mux(
    .sel(RFSrcMuxSel),
    .x0(AddrValue),
    .x1(8'd1),
    .y(wData)
    );
    register U_outBufReg(
    .clk(clk), 
    .reset(reset), 
    .en(outBuf), 
    .d(rData2), 
    .q(outPort)
    );
endmodule

module RegFile (
    input  logic       clk,
    input  logic [2:0] readAddr1,
    input  logic [2:0] readAddr2,
    input  logic [2:0] writeAddr,
    input  logic       writeEn,
    input  logic [7:0] wData,
    output logic [7:0] rData1,
    output logic [7:0] rData2
);
    logic [7:0] mem[0:7];

    always_ff @(posedge clk) begin : blockName
        if (writeEn) mem[writeAddr] <= wData;
    end

    assign rData1 = (readAddr1 == 3'b0) ? 8'b0 : mem[readAddr1];
    assign rData2 = (readAddr2 == 3'b0) ? 8'b0 : mem[readAddr2];
endmodule

// module adder (
//     input  logic [7:0] a,
//     input  logic [7:0] b,
//     output logic [7:0] sum
// );
//     assign sum = a + b;
// endmodule

module ALU_six (
    input  logic [7:0] a,
    input  logic [7:0] b,
    input  logic [2:0] alu_Op,
    output logic [7:0] alu_value
);
    always_comb begin : blockName
        case (alu_Op)
           3'b000 : begin  // +
                assign alu_value = a + b;
           end
           3'b001 : begin  // -
                assign alu_value = a - b;
           end 
           3'b010 : begin  // and
                assign alu_value = a & b;
           end
           3'b011 : begin  // or
                assign alu_value = a | b;
           end
           3'b100 : begin  // xor
                assign alu_value = a ^ b;
           end
           3'b101 : begin  // not RD1
                assign alu_value = ~a;
           end 
            default: alu_value = 8'b0;
        endcase
    end

    
endmodule

module comparator (
    input  logic [7:0] a,
    input  logic [7:0] b,
    output logic       le
);
    assign le = (a <= b) ? 1 : 0;
endmodule

module mux_2x1 (
    input  logic       sel,
    input  logic [7:0] x0,
    input  logic [7:0] x1,
    output logic [7:0] y
);
    always_comb begin : mux
        y = 8'b0;  // latch 방지용
        case (sel)
            1'b0: y = x0;
            1'b1: y = x1;
        endcase
    end
endmodule

module register (
    input logic clk,
    input logic reset,
    input logic en,
    input logic [7:0] d,
    output logic [7:0] q
);
    always_ff @(posedge clk, posedge reset) begin : register
        if (reset) q <= 0;
        else begin 
            if(en) q <= d;
        end
    end
endmodule