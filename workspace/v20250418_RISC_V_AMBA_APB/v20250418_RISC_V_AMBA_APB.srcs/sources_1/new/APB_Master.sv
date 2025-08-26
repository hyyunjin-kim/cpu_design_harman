`timescale 1ns / 1ps

module APB_Master (
    // global siganl
    input logic PCLK,
    input logic PRESET,
    // APB Interface Siganls
    output logic [31:0] PADDR,
    output logic [31:0] PWDATA,
    output logic PWRITE,
    output logic PENABLE,
    output logic PSEL0,
    output logic PSEL1,
    output logic PSEL2,
    output logic PSEL3,
    input logic [31:0] PRDATA0,      // PSEL과 같이 Peripheral 개수만큼 생김. PREADY도.
    input logic [31:0] PRDATA1,
    input logic [31:0] PRDATA2,
    input logic [31:0] PRDATA3,
    input logic PREADY0,  // peripheral 개수만큼 생김 pready
    input logic PREADY1,
    input logic PREADY2,
    input logic PREADY3,
    // Internal Interface Signals
    input  logic transfer,       // 실제 데이터를 보내는? trigger signal // 시스템을 동작하게 하는 최초 신호.
    output logic ready,
    input logic [31:0] addr,
    input logic [31:0] wdata,
    output logic [31:0] rdata,
    input logic write // 1 : write, 0 : read. 그래서 write인지 read인지 알려주는 신호.
);

    logic [31:0] temp_addr_next, temp_addr_reg;
    logic [31:0] temp_wdata_next, temp_wdata_reg;
    logic temp_write_next, temp_write_reg;
    logic       decoder_en;
    logic [3:0] pselx;

    assign PSEL0 = pselx[0];
    assign PSEL1 = pselx[1];
    assign PSEL2 = pselx[2];
    assign PSEL3 = pselx[3];

    // state // IDLE 부터 ACCESS
    typedef enum bit [1:0] {  // enum = 자동 숫자 매핑
        IDLE,   // 필요시 직접 숫자 지정 가능능
        SETUP,
        ACCESS
    } apb_state_e;

    apb_state_e state, state_next;  // 위의 enum에서 사용한 걸로
                                    // 열거형 타입 aph_state_e로 된 변수 state와 state_next를 만든다.

    always_ff @(posedge PCLK, posedge PRESET) begin
        if (PRESET) begin
            state <= IDLE;
            temp_addr_reg <= 0;
            temp_wdata_reg <= 0;
            temp_write_reg <= 0;
        end else begin
            state          <= state_next;
            temp_addr_reg  <= temp_addr_next;
            temp_wdata_reg <= temp_wdata_next;
            temp_write_reg <= temp_write_next;
        end
    end

    always_comb begin
        state_next      = state;
        temp_addr_next  = temp_addr_reg;
        temp_wdata_next = temp_wdata_reg;
        temp_write_next = temp_write_reg;
        PADDR           = temp_addr_reg;
        PWDATA          = temp_wdata_reg;
        PWRITE          = 1'b0;
        PENABLE         = 1'b0;
        decoder_en      = 1'b0;
        case (state)
            IDLE: begin
                decoder_en = 1'b0;
                if (transfer) begin
                    state_next = SETUP;
                    temp_addr_next = addr;   // latching 중요. 임시저장소에 저장. 값을 고정시킨다는 의미.
                    temp_wdata_next = wdata;  // latching
                    temp_write_next = write;  // latching
                end
            end
            SETUP: begin
                decoder_en = 1'b1;
                PADDR = temp_addr_reg;  // 기존의 임시데이터를. 쓴다.
                PENABLE = 1'b0;
                //PSEL1 = 1'b1; //decoder에서 나온 sel된 신호?
                if (temp_write_reg) begin
                    PWRITE = 1'b1;
                    PWDATA = temp_wdata_reg;
                end else begin
                    PWRITE = 1'b0;
                end
                state_next = ACCESS;
            end
            ACCESS: begin
                PADDR = temp_addr_reg;
                PENABLE = 1'b1;
                decoder_en = 1'b1;
                //PSEL1 = 1'b1;
                if (temp_write_reg) begin
                    PWRITE = 1'b1;
                    PWDATA = temp_wdata_reg;  //wdata 유지.
                end else begin
                    PWRITE = 1'b0;
                end
                if (ready) begin
                    state_next = IDLE;
                end
            end
        endcase
    end

    APB_Decoder U_APB_Decoder (
        .en (decoder_en),
        .sel(temp_addr_reg),
        .y  (pselx)
    );

    APB_Mux U_APB_Mux (
        .sel(temp_addr_reg),
        .d0(PRDATA0),
        .d1(PRDATA1),
        .d2(PRDATA2),
        .d3(PRDATA3),
        .r0(PREADY0),
        .r1(PREADY1),
        .r2(PREADY2),
        .r3(PREADY3),
        .rdata(rdata),
        .ready(ready)
    );
endmodule

module APB_Decoder (  // 조합회로
    input logic en,
    input logic [31:0] sel,
    output logic [3:0] y
);
    always_comb begin
        y = 4'b0;  // en이 아니면 
        if (en) begin
            casex (sel)
                // slave가 select high 일때 지정된다다
                32'h1000_0xxx: y = 4'b0001;  //32'h1000_0000 ~ 32'h1000_0fff
                32'h1000_1xxx: y = 4'b0010;  //32'h1000_1000 ~ 32'h1000_1fff
                32'h1000_2xxx: y = 4'b0100;  //32'h1000_2000 ~ 32'h1000_2fff
                32'h1000_3xxx: y = 4'b1000;  //32'h1000_3000 ~ 32'h1000_3fff
            endcase
        end
    end
endmodule

module APB_Mux (
    input logic [31:0] sel,
    input logic [31:0] d0,
    input logic [31:0] d1,
    input logic [31:0] d2,
    input logic [31:0] d3,
    input logic r0,
    input logic r1,
    input logic r2,
    input logic r3,
    output logic [31:0] rdata,
    output logic ready
);

    always_comb begin //cpu는 readdata port가 하나만 있기 때문에. mux를 사용.
        rdata = 32'bx;
        casex (sel)
            32'h1000_0xxx: rdata = d0;  //32'h1000_0000 ~ 32'h1000_0fff
            32'h1000_1xxx: rdata = d1;  //32'h1000_1000 ~ 32'h1000_1fff
            32'h1000_2xxx: rdata = d2;  //32'h1000_2000 ~ 32'h1000_2fff
            32'h1000_3xxx: rdata = d3;  //32'h1000_3000 ~ 32'h1000_3fff
        endcase
    end

    always_comb begin
        ready = 1'bx;
        casex (sel)
            32'h1000_0xxx: ready = r0;  //32'h1000_0000 ~ 32'h1000_0fff
            32'h1000_1xxx: ready = r1;  //32'h1000_1000 ~ 32'h1000_1fff
            32'h1000_2xxx: ready = r2;  //32'h1000_2000 ~ 32'h1000_2fff
            32'h1000_3xxx: ready = r3;  //32'h1000_3000 ~ 32'h1000_3fff
        endcase
    end
endmodule
