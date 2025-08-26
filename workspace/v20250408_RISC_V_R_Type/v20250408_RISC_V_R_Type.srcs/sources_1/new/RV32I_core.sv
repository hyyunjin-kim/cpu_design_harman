`timescale 1ns / 1ps


module RV32I_core(
    input logic clk,
    input logic reset,
    input logic [31:0] instrCode,
    output logic [31:0] instrMemAddr
    );

    logic regFileWe;
    logic [3:0] aluControl;
    
Datapath U_Datapath(
    .*
);

ControlUnit U_ControlUnit(
    .*
);
endmodule
