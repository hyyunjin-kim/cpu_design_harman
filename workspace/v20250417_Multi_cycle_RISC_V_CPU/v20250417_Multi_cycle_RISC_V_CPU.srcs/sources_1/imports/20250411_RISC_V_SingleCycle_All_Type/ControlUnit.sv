`timescale 1ns / 1ps

`include "defines.sv"

module ControlUnit (
    input  logic        clk,
    reset,
    input  logic [31:0] instrCode,
    output logic        regFileWe,
    output logic [ 3:0] aluControl,
    output logic        aluSrcMuxSel,
    output logic        dataWe,
    output logic [ 2:0] RFWDSrcMuxSel,
    output logic        branch,
    output logic        jal,
    output logic        jalr,
    output logic        PCen
);
    wire [6:0] opcode = instrCode[6:0];
    wire [3:0] operators = {
        instrCode[30], instrCode[14:12]
    };  // {func7[5], func3}

    logic [9:0] signals;
    assign {regFileWe, aluSrcMuxSel, dataWe, RFWDSrcMuxSel, branch, jal, jalr} = signals;

    // always_comb begin
    //     signals = 9'b0;
    //     case (opcode)
    //         // {regFileWe, aluSrcMuxSel, dataWe, RFWDSrcMuxSel(3), branch, jal, jalr} = signals
    //         `OP_TYPE_R:  signals = 9'b1_0_0_000_0_0_0;
    //         `OP_TYPE_S:  signals = 9'b0_1_1_000_0_0_0;
    //         `OP_TYPE_L:  signals = 9'b1_1_0_001_0_0_0;
    //         `OP_TYPE_I:  signals = 9'b1_1_0_000_0_0_0;
    //         `OP_TYPE_B:  signals = 9'b0_0_0_000_1_0_0;
    //         `OP_TYPE_LU: signals = 9'b1_0_0_010_0_0_0;
    //         `OP_TYPE_AU: signals = 9'b1_0_0_011_0_0_0;
    //         `OP_TYPE_J:  signals = 9'b1_0_0_100_0_1_0;
    //         `OP_TYPE_JL: signals = 9'b1_0_0_100_0_1_1;
    //     endcase
    // end

    // always_comb begin
    //     aluControl = 4'bx;
    //     case (opcode)
    //         `OP_TYPE_S:  aluControl = `ADD;
    //         `OP_TYPE_L:  aluControl = `ADD;
    //         `OP_TYPE_JL: aluControl = `ADD;  // {func7[5], func3}
    //         `OP_TYPE_I: begin
    //             if (operators == 4'b1101)
    //                 aluControl = operators;  // {1'b1, func3}
    //             else aluControl = {1'b0, operators[2:0]};  // {1'b0, func3}
    //         end
    //         default : aluControl = operators;  // {func7[5], func3}
    //         // `OP_TYPE_R:  aluControl = operators;  // {func7[5], func3}
    //         // `OP_TYPE_B:  aluControl = operators;  // {func7[5], func3}
    //         // `OP_TYPE_LU: aluControl = operators;  // {func7[5], func3}
    //         // `OP_TYPE_AU: aluControl = operators;  // {func7[5], func3}
    //         // `OP_TYPE_J:  aluControl = operators;  // {func7[5], func3}
    //     endcase
    // end

    parameter Fetch = 1, Decode = 2, R_exe = 3, I_exe = 4, L_exe = 5,
              S_exe = 6, B_exe = 7, L_memacc = 8, S_memacc = 9, L_wb = 10;

    logic [3:0] state, next;

    always_ff @(posedge clk or posedge reset) begin : blockName
        if (reset) begin
            state   <= Fetch;
            signals <= 9'b0;
        end else state <= next;
    end

    always_comb begin
        next = state;
        signals = 9'b0;
        case (state)
            Fetch: begin
                PCen = 1'b1;
                next = Decode;
            end
            Decode: begin
                PCen = 1'b0;
                signals = 9'b1_0_0_000_0_0_0;
                begin
                    case (opcode)
                        `OP_TYPE_R: next = R_exe;
                        `OP_TYPE_S: next = S_exe;
                        `OP_TYPE_L: next = L_exe;
                        `OP_TYPE_I: next = I_exe;
                        `OP_TYPE_B: next = B_exe;
                        default: next = Decode;
                    endcase
                end
            end
            R_exe: begin
                signals = 9'b1_0_0_000_0_0_0;
                aluControl = operators;
                next = Fetch;
            end
            I_exe: begin
                signals = 9'b1_1_0_000_0_0_0;
                begin
                    if (operators == 4'b1101)
                        aluControl = operators;  // {1'b1, func3}
                    else aluControl = {1'b0, operators[2:0]};  // {1'b0, func3}
                end
                next = Fetch;
            end
            L_exe: begin
                signals = 9'b1_1_0_001_0_0_0;
                aluControl = `ADD;
                next = L_memacc;
            end
            S_exe: begin
                signals = 9'b0_1_1_000_0_0_0;
                aluControl = `ADD;
                next = S_memacc;
            end
            B_exe: begin
                signals = 9'b0_0_0_000_1_0_0;
                aluControl = operators;
                next = Fetch;
            end
            L_memacc: begin
                signals = 9'b1_1_0_001_0_0_0;
                next = L_wb;
            end
            S_memacc: begin
                signals = 9'b0_1_1_000_0_0_0;
                next = Fetch;
            end
            L_wb: begin
                signals = 9'b1_1_0_001_0_0_0;
                next = Fetch;
            end
        endcase
    end
endmodule
