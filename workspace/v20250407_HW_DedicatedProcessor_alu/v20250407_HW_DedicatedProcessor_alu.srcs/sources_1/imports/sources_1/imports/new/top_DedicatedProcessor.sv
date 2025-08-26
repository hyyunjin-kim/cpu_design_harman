`timescale 1ns / 1ps


module top_DedicatedProcessor (
    input  logic       clk,
    input  logic       reset,
    output logic [7:0] outPort
);

    logic RFSrcMuxSel;
    logic [2:0] readAddr1; // i
    logic [2:0] readAddr2; // sum
    logic [2:0] writeAddr;
    logic writeEn;
    logic outBuf;

    logic iLe10;
    logic [2:0] alu_op;

    DataPath U_Datapath(
        .*
);

    ControlUnit U_Control(
        .*
    );
endmodule
