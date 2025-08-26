`timescale 1ns / 1ps

module FndController_Periph (
    // global signal
    input logic PCLK,
    input logic PRESET,
    // APB Interface Signals
    input  logic [ 3:0] PADDR,  // 주소 0, 4, 8만 받아오기 위해서!! 4bit만 받는다.
    input logic [31:0] PWDATA,
    input logic PWRITE,
    input logic PENABLE,
    input logic PSEL,
    output logic [31:0] PRDATA,
    output logic PREADY,
    // outport signals
    output logic [3:0] fndCom,
    output logic [7:0] fndFont
);

    logic        fcr;
    // logic [3:0] fmr;
    logic [13:0] fdr;
    logic [ 3:0] fpr;

    APB_SlaveIntf_FndController U_APB_Intf_FndController (.*);
    FndController U_FndController (.*);
endmodule

module APB_SlaveIntf_FndController (
    // global signal
    input  logic        PCLK,
    input  logic        PRESET,
    // APB Interface Signals
    input  logic [ 3:0] PADDR,
    input  logic [31:0] PWDATA,
    input  logic        PWRITE,
    input  logic        PENABLE,
    input  logic        PSEL,
    output logic [31:0] PRDATA,
    output logic        PREADY,
    // internal signals
    output logic        fcr,
    // output logic [ 7:0] fmr,
    output logic [13:0] fdr,
    output logic [ 3:0] fpr
);
    logic [31:0] slv_reg0, slv_reg1, slv_reg2;  //, slv_reg3;

    assign fcr = slv_reg0[0];
    //assign fmr = slv_reg1[3:0];
    assign fdr = slv_reg1[13:0];
    assign fpr = slv_reg2[3:0];

    always_ff @(posedge PCLK, posedge PRESET) begin
        if (PRESET) begin
            slv_reg0 <= 0;
            slv_reg1 <= 0;
            slv_reg2 <= 0;
            // slv_reg3 <= 0;
        end else begin
            if (PSEL && PENABLE) begin
                PREADY <= 1'b1;
                if (PWRITE) begin
                    case (PADDR[3:2])
                        2'd0: slv_reg0 <= PWDATA;
                        2'd1: slv_reg1 <= PWDATA;
                        2'd2: slv_reg2 <= PWDATA;
                        // 2'd3: slv_reg3 <= PWDATA;
                    endcase
                end else begin
                    PRDATA <= 32'bx;
                    case (PADDR[3:2])
                        2'd0: PRDATA <= slv_reg0;
                        2'd1: PRDATA <= slv_reg1;
                        2'd2: PRDATA <= slv_reg2;
                        // 2'd3: PRDATA <= slv_reg3;
                    endcase
                end
            end else begin
                PREADY <= 1'b0;
            end
        end
    end

endmodule

module FndController (
    input  logic        PCLK,
    input  logic        PRESET,
    input  logic        fcr,
    input  logic [13:0] fdr,
    input  logic [ 3:0] fpr,
    output logic [ 3:0] fndCom,
    output logic [ 7:0] fndFont
);

    reg [3:0] fndCom1;
    assign fndCom = fcr ? fndCom1 : 4'b1111;

    fndController1 u_fnd (
        .clk(PCLK),
        .reset(PRESET),
        .fndData(fdr),
        .fndDot(~fpr),
        .fndCom(fndCom1),
        .fndFont(fndFont)
    );

endmodule
