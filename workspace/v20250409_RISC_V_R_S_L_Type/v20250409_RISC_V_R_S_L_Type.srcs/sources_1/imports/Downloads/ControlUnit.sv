`timescale 1ns / 1ps

`include "defines.sv"

module ControlUnit (
    input  logic [31:0] instrCode,
    output logic        regFileWe,
    output logic [ 3:0] aluControl,
    output logic        aluSrcMuxSel,
    output logic        dataWe,
    output logic        wDataMuxSel
);
    wire [6:0] opcode = instrCode[6:0];
    wire [3:0] operator = {
        instrCode[30], instrCode[14:12]
    };  // {func7[5], func3}

    logic [3:0] signals;
    assign {regFileWe, aluSrcMuxSel, dataWe, wDataMuxSel} = signals;

    always_comb begin
        signals = 4'bx;
        case (opcode)
            `OP_TYPE_R: signals = 4'b1_0_0_0;  // R-Type 
            `OP_TYPE_S: signals = 4'b0_1_1_0;  // S-Type
            `OP_TYPE_L: signals = 4'b1_0_0_1;  // L-Type
            `OP_TYPE_I: signals = 4'b1_1_0_0;  // I-Type
        endcase
    end

    always_comb begin
        aluControl = 4'bx;
        case (opcode)
            `OP_TYPE_R: aluControl = operator; 
            `OP_TYPE_S: aluControl = `ADD;
            `OP_TYPE_L: aluControl = `ADD;
            `OP_TYPE_I: begin
                        if(operator == 4'b1101) aluControl = operator;
                        else aluControl = {1'b0,operator[2:0]};
                        end
        endcase
    end
endmodule
