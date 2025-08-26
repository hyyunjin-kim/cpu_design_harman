`timescale 1ns / 1ps

module DHT11_periph (
    // global signal
    input  logic        PCLK,
    input  logic        PRESET,
    // APB Interface Signals
    input  logic [ 4:0] PADDR,
    input  logic [31:0] PWDATA,
    input  logic        PWRITE,
    input  logic        PENABLE,
    input  logic        PSEL,
    output logic [31:0] PRDATA,
    output logic        PREADY,
    inout  logic        dht_io
);
    logic [7:0] dhir;
    logic [7:0] dhdr;
    logic [7:0] dtir;
    logic [7:0] dtdr;
    logic [7:0] dcr;
    logic       dcr_L;
    logic [3:0] s_led;  // dsr
    logic       dht_done;
    logic       dtr;    // trigger

    APB_SlaveIntf_DHT U_APB_Intf_DHT (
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
        .dhir(dhir),
        .dhdr(dhdr),
        .dtir(dtir),
        .dtdr(dtdr),
        .dcr(dcr),
        .dsr(s_led),
        .dht_done(dht_done),
        .dtr(dtr)
    );
    DHT_11_sensor U_DHT11 (
        .clk(PCLK),
        .rst(PRESET),
        .led(s_led),  // dsr
        .dhir(dhir),
        .dhdr(dhdr),
        .dtir(dtir),
        .dtdr(dtdr),
        .dcr(dcr),
        .dht_io(dht_io),
        .dht_done(dht_done),
        .dtr(dtr)
    );
endmodule

module APB_SlaveIntf_DHT (
    input  logic        PCLK,
    input  logic        PRESET,
    input  logic [ 4:0] PADDR,
    input  logic [31:0] PWDATA,
    input  logic        PWRITE,
    input  logic        PENABLE,
    input  logic        PSEL,
    output logic [31:0] PRDATA,
    output logic        PREADY,
    input  logic [ 7:0] dhir,
    input  logic [ 7:0] dhdr,
    input  logic [ 7:0] dtir,
    input  logic [ 7:0] dtdr,
    input  logic [ 7:0] dcr,
    input  logic        dcr_L,
    input  logic [ 3:0] dsr,
    input  logic        dht_done,
    output logic        dtr
);
    logic [31:0]
        slv_reg0,
        slv_reg1,
        slv_reg2,
        slv_reg3,
        slv_reg4,
        slv_reg5,
        slv_reg6,
        slv_reg7;

    always_ff @(posedge PCLK, posedge PRESET) begin
        if (PRESET) begin
            slv_reg0 <= 0;
            slv_reg1 <= 0;
            slv_reg2 <= 0;
            slv_reg3 <= 0;
            slv_reg4 <= 0;
            slv_reg5 <= 0;
            slv_reg6 <= 0;
            slv_reg7 <= 0;
        end else begin
                dtr           <= slv_reg0[0];
                slv_reg7[3:0] <= dsr;
            if (dht_done) begin
                slv_reg1[7:0] <= dhir;
                slv_reg2[7:0] <= dhdr;
                slv_reg3[7:0] <= dtir;
                slv_reg4[7:0] <= dtdr;
                slv_reg5[7:0] <= dcr;
                slv_reg6[0]   <= dcr_L;
            end

            if (PSEL && PENABLE) begin
                PREADY <= 1'b1;
                if (PWRITE) begin
                    case (PADDR[4:2])
                        3'd0: slv_reg0 <= PWDATA;
                    endcase
                end else begin
                    PRDATA <= 32'bx;
                    case (PADDR[4:2])
                        3'd0: PRDATA <= slv_reg0;
                        3'd1: PRDATA <= slv_reg1;
                        3'd2: PRDATA <= slv_reg2;
                        3'd3: PRDATA <= slv_reg3;
                        3'd4: PRDATA <= slv_reg4;
                        3'd5: PRDATA <= slv_reg5;
                        3'd6: PRDATA <= slv_reg6;
                    endcase
                end
            end else begin
                PREADY <= 1'b0;
            end
        end
    end
endmodule
/////////////////////////////////////////////////////////
module DHT_11_sensor (
    input  logic       clk,
    input  logic       rst,
    //input logic btn_start,
    output logic [3:0] led,
    //output logic led_check1,
    output logic [7:0] dhir,      // humidity integral
    output logic [7:0] dhdr,      // decimal
    output logic [7:0] dtir,      // temporary integral
    output logic [7:0] dtdr,      // decimal
    output logic [7:0] dcr,       // checksum
    output logic       dcr_L,     // checksum_LED
    inout  logic       dht_io,
    output logic       dht_done,
    input  logic       dtr

    // input sw_mode,
    // output [7:0] fnd_font,
    // output [3:0] fnd_comm
);

    //logic [39:0] w_data;
    logic w_tick_1us;
    // wire w_btn_start;

    // btn_debounce U_BTN (
    //     .clk  (clk),
    //     .reset(rst),
    //     .i_btn(btn_start),
    //     .o_btn(w_btn_start)
    // );
    tick_1us_gen U_tick_1us (
        .clk(clk),
        .rst(rst),
        .tick_1us(w_tick_1us)
    );
    DHT_11_controller U_DHT_CU (
        .clk(clk),
        .rst(rst),
        // .btn_start(w_btn_start),
        .tick_1us(w_tick_1us),
        .led_m(led),
        .dht_io(dht_io),
        .dhir(dhir),
        .dhdr(dhdr),
        .dtir(dtir),
        .dtdr(dtdr),
        .dcr(dcr),
        .dcr_L(dcr_L),
        .dht_done(dht_done),
        .dtr(dtr)
    );
    // fnd_controller U_FND (      // fnd 띄우는 건 c언어에서 한다.
    //     .clk(clk),
    //     .reset(rst),
    //     .measure_value(w_data),
    //     .sw_mode(sw_mode),
    //     .fnd_font(fnd_font),
    //     .fnd_comm(fnd_comm),
    //     .led_check1(led_check1)
    // );

endmodule


module tick_1us_gen (
    input  logic clk,
    input  logic rst,
    output logic tick_1us
);

    localparam TICK_COUNT = 100;  // 10ms at 100MHz clock
    localparam CNT_WIDTH = $clog2(TICK_COUNT);

    logic [CNT_WIDTH-1:0] count_reg, count_next;
    logic tick_reg, tick_next;

    assign tick_1us = tick_reg;

    // 시퀀셜 로직: 레지스터 업데이트
    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            count_reg <= 0;
            tick_reg  <= 0;
        end else begin
            count_reg <= count_next;
            tick_reg  <= tick_next;
        end
    end

    // 조합 로직: 다음 상태 결정
    always_comb begin
        count_next = count_reg;
        tick_next  = 1'b0;

        if (count_reg == TICK_COUNT - 1) begin
            count_next = 0;
            tick_next  = 1'b1;
        end else begin
            count_next = count_reg + 1;
        end
    end

endmodule

module DHT_11_controller (
    input  logic       clk,
    input  logic       rst,
    //input btn_start,
    input  logic       tick_1us,
    output       [3:0] led_m,     // state랑 message 출력
    // output logic [39:0] data,
    inout  logic       dht_io,
    // internal signals    
    // output logic [13:0] dhr,       // 10진수 정수.소수 4자리리
    // output logic [13:0] dtr,
    output logic [7:0] dhir,
    output logic [7:0] dhdr,
    output logic [7:0] dtir,
    output logic [7:0] dtdr,
    output logic [7:0] dcr,
    output logic       dcr_L,
    output logic       dht_done,
    input  logic       dtr        // trigger
);
    // parameter IDLE = 3'b000, START = 3'b001, WAIT = 3'b010, SYNC_LOW = 3'b011, SYNC_HIGH = 3'b100,
    //           DATA_SYNC = 3'b101 , DATA_DC = 3'b110, STOP = 3'b111;

    parameter TRIG = 1, IDLE = 2, START = 3, WAIT = 4, SYNC_LOW = 5, SYNC_HIGH = 6,  
              DATA_SYNC = 7, DATA_DC = 8, STOP = 9;  // IDLE일때 불 하나라도 들어오는 것을 보기 위해 1로 설정

    logic [3:0] state, next;
    logic [$clog2(20000)-1:0] cnt_reg, cnt_next;
    logic io_out_reg, io_out_next;
    logic out_en_reg, out_en_next;
    logic [5:0]
        data_cnt_reg, data_cnt_next;  // 0~40까지 데이터 수 세주기용
    logic [39:0]
        data_total_reg, data_total_next;  // 40bit짜리 데이터 주머니
    logic [$clog2(10_000_000)-1 : 0]
        cnt_10s_reg, cnt_10s_next;  //$clog2(10_000_000)-1 23
    logic dht_done_reg, dht_done_next;

    assign led_m = state;
    assign dht_io = (out_en_reg) ? io_out_reg : 1'bz;
    // assign data   = data_total_reg;
    assign dhir = data_total_reg[39:32];
    assign dhdr = data_total_reg[31:24];
    assign dtir = data_total_reg[23:16];
    assign dtdr = data_total_reg[15:8];
    assign dcr = data_total_reg[7:0];

    assign dht_done = dht_done_reg;

    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            state <= IDLE;
            cnt_reg <= 0;
            io_out_reg <= 1;
            out_en_reg <= 0;
            data_cnt_reg <= 0;
            data_total_reg <= 0;
            cnt_10s_reg <= 0;
            dht_done_reg <= 0;
        end else begin
            state <= next;
            cnt_reg <= cnt_next;
            io_out_reg <= io_out_next;
            out_en_reg <= out_en_next;
            data_cnt_reg <= data_cnt_next;
            data_total_reg <= data_total_next;
            cnt_10s_reg <= cnt_10s_next;
            dht_done_reg <= dht_done_next;
        end
    end

    always_comb begin
        next = state;
        cnt_next = cnt_reg;
        io_out_next = io_out_reg;
        out_en_next = out_en_reg;
        data_cnt_next = data_cnt_reg;
        data_total_next = data_total_reg;
        cnt_10s_next = cnt_10s_reg;
        dht_done_next = dht_done_reg;

        case (state)
            TRIG: begin
                if (dtr) begin
                    next = IDLE;
                end
            end
            IDLE: begin
                io_out_next = 1;
                out_en_next = 1;  // 항상 출력모드로 설정
                //cnt_10s_next = 0;
                if (tick_1us) begin
                    dht_done_next = 0;
                    if (cnt_10s_reg == 100 - 1) begin  //10_000_000
                        data_total_next = 0;
                        next = START;
                        cnt_next = 0;
                        cnt_10s_next = 0;
                    end else begin
                        cnt_10s_next = cnt_10s_reg + 1;
                    end
                end
            end
            START: begin
                io_out_next = 0;
                if (tick_1us) begin
                    if (cnt_reg == 18000 - 1) begin
                        next = WAIT;
                        cnt_next = 0;
                    end else begin
                        cnt_next = cnt_reg + 1;
                    end
                end
            end
            WAIT: begin
                io_out_next = 1;
                if (tick_1us) begin
                    if (cnt_reg == 30 -1 ) begin
                        next = SYNC_LOW;
                        cnt_next = 0;
                        out_en_next = 0;
                    end else begin
                        cnt_next = cnt_reg + 1;
                    end
                end
            end
            //     READ : begin
            //         out_en_next = 0;
            //         if(tick_1us) begin
            //             if (cnt_reg == 80) begin
            //                 next = IDLE;
            //                 cnt_next = 0;
            //             end else begin
            //                cnt_next = cnt_reg + 1; 
            //             end
            //         end
            //         if (dht_io == 1'b0) begin  // dht_io가 아웃풋이 아니라 센서로부터 들어오는 인풋이 된다.
            //             led_check_next = 1'b1;  // 값이 이제 30us 후 DHT로 넘어가면서 값이 0으로 떨어져 led 켜지기기
            //         end else begin
            //             led_check_next = 1'b0;
            //         end
            //     end
            SYNC_LOW: begin  // 3
                if (tick_1us) begin
                    if (cnt_reg == 20-1) begin
                        if (dht_io) begin
                            next = SYNC_HIGH;
                            cnt_next = 0;
                        end
                    end else begin
                        cnt_next = cnt_reg + 1;
                    end
                end
            end
            SYNC_HIGH: begin  // 4
                if (tick_1us) begin
                    if (dht_io == 0) begin
                        next = DATA_SYNC;
                    end
                end
            end
            DATA_SYNC: begin  // 5
                if (tick_1us) begin
                    if (data_cnt_reg == 40-1) begin
                        data_cnt_next = 0;
                        next = STOP;
                        cnt_next = 0;
                    end else begin
                        if (dht_io) begin
                            next = DATA_DC;
                            cnt_next = 0;
                        end
                    end
                end
            end
            DATA_DC: begin  // 6
                if (tick_1us) begin
                    if (dht_io) begin
                        cnt_next = cnt_reg + 1;
                    end else begin
                        if (cnt_reg > 40) begin
                            data_total_next = {data_total_reg[38:0], 1'b1};
                        end else begin
                            data_total_next = {data_total_reg[38:0], 1'b0};
                        end
                        data_cnt_next = data_cnt_reg + 1;
                        next = DATA_SYNC;
                        cnt_next = 0;
                    end
                end
            end
            STOP: begin
                if (tick_1us) begin
                    if (cnt_reg == 50-1) begin
                        cnt_next = 0;
                        next = IDLE;
                        dht_done_next = 1;
                    end else begin
                        cnt_next = cnt_reg + 1;
                    end
                end
            end
        endcase
    end

    always_comb begin
        if (data_cnt_reg == 40) begin
            if (data_total_reg[7:0] == dhir + dhdr + dtir + dtdr) begin
                dcr_L = 1;
            end else begin
                dcr_L = 0;
            end
        end
    end
endmodule
