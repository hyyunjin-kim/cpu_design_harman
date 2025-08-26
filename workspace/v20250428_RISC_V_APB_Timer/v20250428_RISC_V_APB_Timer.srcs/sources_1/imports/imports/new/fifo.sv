`timescale 1ns / 1ps

module FIFO_Periph (
    // global signal
    input logic PCLK,
    input logic PRESET,
    // APB Interface Signals
    input logic [ 3:0] PADDR,  // 주소 0, 4, 8만 받아오기 위해서!! 4bit만 받는다.
    input logic [31:0] PWDATA,
    input logic PWRITE,
    input logic PENABLE,
    input logic PSEL,
    output logic [31:0] PRDATA,
    output logic PREADY
);
    logic wr_en, rd_en;
    logic empty, full;

    logic [1:0] fsr;
    // logic [3:0] fmr;
    logic [7:0] fwd;
    logic [7:0] frd;
    logic [ 7:0] wdata;
    logic [ 7:0] rdat;

    APB_SlaveIntf_FIFO U_APB_SlaveIntf_FIFO (
        // global signal
        .PCLK(PCLK),
        .PRESET(PRESET),
        // APB Interface Signals
        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PWRITE(PWRITE),
        .PENABLE(PENABLE),
        .PSEL(PSEL),
        .PRDATA(PRDATA),
        .PREADY(PREADY),
        // internal signals
        .empty(empty),
        .full(full),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .wdata(wdata),
        .rdata(rdata)
    );

    fifo U_fifo (
        .clk  (PCLK),
        .reset(PRESET),
        // write side
        .wdata(fwd),
        .wr_en(wr_en),
        .full (full),
        // read side
        .rdata(PRDATA),
        .rd_en(rd_en),
        .empty(empty)
    );
endmodule

module APB_SlaveIntf_FIFO (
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
    input  logic [ 1:0] fsr,
    output logic [ 7:0] fwd,
    input  logic [ 7:0] frd,
    // enable signals
    output logic        wr_en,
    output logic        rd_en,
    input  logic        empty,
    input  logic        full,
    output logic [ 7:0] wdata,
    input  logic [ 7:0] rdata
);
    logic [31:0] slv_reg0, slv_reg1, slv_reg2;  //, slv_reg3;


    assign slv_reg0[1] = empty;
    assign slv_reg0[0] = full;
    assign fwd = slv_reg1[7:0];
    assign slv_reg2[7:0] = frd;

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
                        2'd0: ;
                        2'd1: slv_reg1 <= PWDATA;
                        2'd2: ;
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

    localparam IDLE = 2'b00, READ = 2'b01, WRITE = 2'b10;

    logic [1:0] state, next;

    always_ff @(posedge PCLK, posedge PRESET) begin : blockName
        if (PRESET) begin
            state <= IDLE;
        end else begin
            state <= next;
        end
    end

    always_comb begin
        PREADY = 1'b0;
        next   = state;
        wr_en  = 1'b0;
        rd_en  = 1'b0;
        if (PSEL && PENABLE) begin
            case (state)
                IDLE: begin
                    wr_en  = 1'b0;
                    rd_en  = 1'b0;
                    PREADY = 1'b0;
                    if (PWRITE == 1'b1 && !full) begin  // slv_reg0[0] > PWRITE
                        next  = WRITE;
                        wr_en = 1'b1;
                    end else if (PWRITE == 1'b0 && !empty) begin
                        next  = READ;
                        rd_en = 1'b1;
                    end else next = IDLE;  // full or empty
                end

                READ: begin
                    PREADY = 1'b1;
                    //rd_en = 1'b1;
                    next   = IDLE;
                end

                WRITE: begin
                    PREADY = 1'b1;
                    //wr_en = 1'b1;
                    next   = IDLE;
                end

            endcase
        end else begin
            PREADY <= 1'b0;
        end
    end
endmodule
//////////////////////////////////////////////////////////////////////////////////////
module fifo (
    input  logic       clk,
    input  logic       reset,
    // write side
    input  logic [7:0] wdata,
    input  logic       wr_en,
    output logic       full,
    // read side
    output logic [7:0] rdata,
    input  logic       rd_en,
    output logic       empty
);

    logic [1:0] wr_ptr, rd_ptr;

    ram_fifo U_RAM_fifo (
        .*,
        .wr_en(wr_en & ~full),
        .wAddr(wr_ptr),
        .rAddr(rd_ptr)
    );

    fifo_control_unit U_FIFO_CONTROL_UNIT (.*);
endmodule

module ram_fifo (
    input  logic       clk,
    input  logic [1:0] wAddr,
    input  logic [7:0] wdata,
    input  logic       wr_en,
    input  logic [1:0] rAddr,
    output logic [7:0] rdata,
    input  logic       rd_en
);
    logic [7:0] mem[0:2**2-1];

    always_ff @(posedge clk) begin
        if (wr_en) begin
            mem[wAddr] <= wdata;
        end
    end

    assign rdata = mem[rAddr];
endmodule

module fifo_control_unit (
    input  logic       clk,
    input  logic       reset,
    // write side
    output logic [1:0] wr_ptr,
    input  logic       wr_en,
    output logic       full,
    // read side
    output logic [1:0] rd_ptr,
    input  logic       rd_en,
    output logic       empty
);

    localparam READ = 2'b01, WRITE = 2'b10, READ_WRITE = 2'b11;
    logic [1:0] wr_ptr_reg, wr_ptr_next, rd_ptr_reg, rd_ptr_next;
    logic empty_reg, empty_next, full_reg, full_next;

    assign wr_ptr = wr_ptr_reg;
    assign rd_ptr = rd_ptr_reg;
    assign empty  = empty_reg;
    assign full   = full_reg;

    logic [1:0] fifo_state;
    assign fifo_state = {wr_en, rd_en};

    always_ff @(posedge clk, posedge reset) begin
        if (reset) begin
            wr_ptr_reg <= 0;
            rd_ptr_reg <= 0;
            full_reg   <= 1'b0;
            empty_reg  <= 1'b1;
        end else begin
            wr_ptr_reg <= wr_ptr_next;
            rd_ptr_reg <= rd_ptr_next;
            full_reg   <= full_next;
            empty_reg  <= empty_next;
        end
    end

    always_comb begin : fifo_comb
        empty_next  = empty_reg;
        wr_ptr_next = wr_ptr_reg;
        rd_ptr_next = rd_ptr_reg;
        full_next   = full_reg;
        case (fifo_state)
            READ: begin
                if (empty_reg == 1'b0) begin
                    full_next   = 1'b0;
                    rd_ptr_next = rd_ptr_reg + 1;
                    if (rd_ptr_next == wr_ptr_reg) begin
                        empty_next = 1'b1;
                    end
                end
            end
            WRITE: begin
                if (full == 1'b0) begin
                    empty_next  = 1'b0;
                    wr_ptr_next = wr_ptr_reg + 1;
                    if (wr_ptr_next == rd_ptr_reg) begin
                        full_next = 1'b1;
                    end
                end
            end
            READ_WRITE: begin
                if (empty_reg == 1'b1) begin
                    wr_ptr_next = wr_ptr_reg + 1;
                    empty_next  = 1'b0;
                end else if (full_reg == 1'b1) begin
                    rd_ptr_next = rd_ptr_reg + 1;
                    full_next   = 1'b0;
                end else begin
                    wr_ptr_next = wr_ptr_reg + 1;
                    rd_ptr_next = rd_ptr_reg + 1;
                end
            end
        endcase
    end
endmodule
