`timescale 1ns / 1ps

module top_counter_up_down (
    input        clk,
    input        reset,
    input btn_mode,
    input btn_run_stop,
    input btn_clear,
    input btn_up_down,
    output [3:0] fndCom,
    output [7:0] fndFont,
    output tx,
    input rx
);  
    wire [13:0] fndData;
    wire [ 3:0] fndDot;
    wire en, clear, mode, version;
    wire [7:0] rx_data;
    wire rx_done;
    wire [7:0] tx_data;
    wire tx_start;
    wire tx_busy;
    wire tx_done;

    wire o_btn_mode, o_btn_run_stop, o_btn_clear, o_btn_up_down;
    wire [13:0] time_data;

    wire [3:0] st_fndDot, ct_fndDot;
    wire [13:0] count;

    uart U_Uart(
    // global port
        .clk(clk),
        .reset(reset),
    // tx side port
        .tx_data(tx_data),
        .tx_start(tx_start),
        .tx_busy(tx_busy),
        .tx_done(tx_done),
        .tx(tx),
    // rx side port
        .rx_data(rx_data),
        .rx_done(rx_done),
        .rx(rx)
    );

    btn_debounce U_Btn_debounce_Mode(
        .clk(clk), 
        .reset(reset),
        .i_btn(btn_mode),
        .o_btn(o_btn_mode)
    );

    btn_debounce U_Btn_debounce_Run_Stop(
        .clk(clk), 
        .reset(reset),
        .i_btn(btn_run_stop),
        .o_btn(o_btn_run_stop)
    );

    btn_debounce U_Btn_debounce_Clear(
        .clk(clk), 
        .reset(reset),
        .i_btn(btn_clear),
        .o_btn(o_btn_clear)
    );

    btn_debounce U_Btn_debounce_Up_Down(
        .clk(clk), 
        .reset(reset),
        .i_btn(btn_up_down),
        .o_btn(o_btn_up_down)
    );

    control_unit U_ControlUnit (
        .clk        (clk),
        .reset      (reset),
        // btn
        .btn_mode(o_btn_mode),
        .btn_run_stop(o_btn_run_stop),
        .btn_clear(o_btn_clear),
        .btn_up_down(o_btn_up_down),
        // tx side port
        .tx_data(tx_data),
        .tx_start(tx_start),
        .tx_busy(tx_busy),
        .tx_done(tx_done),
        // rx side port
        .rx_data(rx_data),
        .rx_done(rx_done),
        // data path side
        .en         (en),  //run_stop
        .clear      (clear),
        .mode       (mode),
        .version (version)
    );

    stopwatch U_Stopwatch(
        .clk(clk), 
        .reset(reset),
        .en(en),
        .clear(clear),
        .time_data(time_data),
        .st_dot_data(st_fndDot)
    );

    counter_up_down U_Counter_up_down (
        .clk     (clk),
        .reset   (reset),
        .en      (en),
        .clear   (clear),
        .mode    (mode),
        .count   (count),
        .dot_data(ct_fndDot)
    );

    Mux_2x1 U_Mux_2x1(
        .time_data(time_data),
        .version(version),
        .count(count),
        .fnd_data(fndData),
        .st_fndDot(st_fndDot), 
        .ct_fndDot(ct_fndDot),
        .fnd_Dot(fndDot)
    );

    fndController U_FndController (
        .clk    (clk),
        .reset  (reset),
        .fndData(fndData),
        .fndDot (fndDot),
        .fndCom (fndCom),
        .fndFont(fndFont),
        .version(version)
    );

endmodule

module Mux_2x1(
    input [13:0] time_data,
    input version,
    input [13:0] count,
    input [3:0] st_fndDot, ct_fndDot,
    output [13:0] fnd_data,
    output [3:0] fnd_Dot
);

    assign fnd_data = (version) ? time_data : count;
    assign fnd_Dot = (version) ? st_fndDot : ct_fndDot;


endmodule



module control_unit (
    input      clk,
    input      reset,
    // btn
    input btn_mode,
    input btn_run_stop,
    input btn_clear,
    input btn_up_down,
    // tx side port
    output reg [7:0] tx_data,
    output reg tx_start,
    input tx_busy,
    input tx_done,
    // rx side port
    input [7:0] rx_data,
    input rx_done,
    // data path sode port
    output reg en, // run_stop
    output reg clear,
    output reg mode,
    output reg version
);
    localparam STOP = 0, RUN = 1, CLEAR = 2;
    localparam UP = 0, DOWN = 1;
    localparam IDLE = 0, ECHO = 1;
    localparam STOPWATCH = 0, COUNTER = 1;
    reg [1:0] state, state_next;
    reg mode_state, mode_state_next;
    reg echo_state, echo_state_next;
    reg stop_state, stop_state_next;

    always @(posedge clk, posedge reset) begin
        if (reset) begin
            state <= STOP;
            mode_state <= UP;
            echo_state <= IDLE;
            stop_state <= STOPWATCH;
        end else begin
            state <= state_next;
            mode_state <= mode_state_next;
            echo_state <= echo_state_next;
            stop_state <= stop_state_next;
        end
    end

    always @(*) begin
        echo_state_next = echo_state;
        tx_data = 0;
        tx_start = 1'b0;
        case(echo_state)
            IDLE: begin
                tx_data = 0;
                tx_start = 1'b0;
                if (rx_done) begin
                    echo_state_next = ECHO;
                    // echo_temp_next = rx_data;
                end
            end

            ECHO: begin
                if (tx_done) begin
                    echo_state_next = IDLE;
                end else begin
                    tx_data = rx_data;
                    tx_start = 1'b1;
                end
            end
        endcase
    end
    // 모드  ? ?.
    always @(*) begin
        stop_state_next = stop_state;
        version = 1'b0;
        case (stop_state)
            STOPWATCH: begin
                version = 1'b0;
                if(rx_done) begin
                    if (rx_data == "v" || rx_data == "V") stop_state_next = COUNTER;
                end
                if(btn_mode) stop_state_next = COUNTER;
            end

            COUNTER: begin
                version = 1'b1;
                if(rx_done) begin
                    if (rx_data == "v" || rx_data == "V") stop_state_next = STOPWATCH;
                end
                if(btn_mode) stop_state_next = STOPWATCH;
            end
        endcase
    end
    // ?  ?  ?  .
    always @(*) begin
        mode_state_next = mode_state;
        mode = 1'b0;
        case (mode_state)
            UP: begin
                mode = 1'b0;
                if(rx_done) begin
                    if (rx_data == 8'h4d || rx_data == 8'h6d) mode_state_next = DOWN;
                end
                    if (btn_up_down) begin
                        mode_state_next = DOWN;
                    end
                end

            DOWN: begin
                mode = 1'b1;
                if(rx_done) begin
                    if (rx_data == 8'h4d || rx_data == 8'h6d) mode_state_next = UP;
                end
                    if (btn_up_down) begin
                        mode_state_next = UP;
                    end
                end
        endcase
    end

    always @(*) begin
        state_next = state;
        en         = 1'b0;
        clear      = 1'b0;
    //    mode       = 1'b0;
        case (state)
            STOP: begin
                en = 1'b0;
                clear = 1'b0;
                if (rx_done) begin
                    if (rx_data == 8'h52 || rx_data == 8'h72) state_next = RUN;
                    else if (rx_data == 8'h43 || rx_data == 8'h63) state_next = CLEAR;
                end
                if (btn_run_stop) state_next = RUN;
                if (btn_clear) state_next = CLEAR;
            end

            RUN: begin
                en = 1'b1;
                clear = 1'b0;
                if (rx_done) begin
                    if (rx_data == 8'h53 || rx_data == 8'h73) state_next = STOP;
                end
                if (btn_run_stop) begin
                    state_next = STOP;
                end
            end

            CLEAR: begin
                en = 1'b0;
                clear = 1'b1;
                state_next = STOP;
            end
        endcase
    end
endmodule


module stopwatch (
    input clk, 
    input reset,
    input en,
    input clear,
    output [13:0] time_data,
    output [3:0] st_dot_data
);

    wire [3:0] time_msec;
    wire [5:0] time_sec;
    wire [3:0] time_min;

    assign time_data = {time_msec, time_sec, time_min};

    wire w_clk_10hz;
    wire w_msec, w_sec;

    clk_div_10hz U_Clk_Div_10Hz (
        .clk  (clk),
        .reset(reset),
        .tick (w_clk_10hz),
        .en   (en),
        .clear(clear)
    );

    timecounter #(.FCOUNT(10)) U_Timecounter_msec( 
        .clk(clk), 
        .reset(reset), 
        .en(en),
        .clear(clear),
        .clk_10hz(w_clk_10hz),
        .tick(w_msec),
        .o_time(time_msec)
    );

    timecounter #(.FCOUNT(60)) U_Timecounter_sec( 
        .clk(clk), 
        .reset(reset), 
        .en(en),
        .clear(clear),
        .clk_10hz(w_msec),
        .tick(w_sec),
        .o_time(time_sec)
    );

    timecounter #(.FCOUNT(10)) U_Timecounter_min( 
        .clk(clk), 
        .reset(reset), 
        .en(en),
        .clear(clear),
        .clk_10hz(w_sec),
        .tick(),
        .o_time(time_min)
    );

    comp_dot_stopwatch U_Comp_Dot (
        .count(time_msec),
        .dot_data(st_dot_data)
    );

endmodule



module timecounter #(parameter FCOUNT = 10) ( 
    input clk, 
    input reset, 
    input en,
    input clear,
    input clk_10hz,
    output tick,
    output [$clog2(FCOUNT)-1:0] o_time
);

    // parameter FCOUNT = 10;

    reg [$clog2(FCOUNT)-1:0] counter_sec;
    reg tick_sec;

    assign tick = tick_sec;
    assign o_time = counter_sec;

    reg tick_set;
    
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            counter_sec <= 0;
            tick_sec <= 0;
            tick_set <= 0;
        end else begin
            if (clear) begin
                counter_sec <= 0;
                tick_sec <= 0;
                tick_set <= 0;
            end else if (en) begin
                if (tick_set) begin
                    tick_sec <= 0;
                    tick_set <= 0;
                end else if (clk_10hz) begin
                    if (counter_sec == FCOUNT-1) begin
                        counter_sec <= 0;
                        tick_sec <= 1;
                        tick_set <= 1;
                    end else begin
                        counter_sec <= counter_sec + 1;
                    end
                end
            end else begin
                tick_sec <= 0;
                tick_set <= 0;
            end
        end
    end
    endmodule


module comp_dot_stopwatch  (
    input  [3:0] count,
    output [3:0] dot_data
);
    assign dot_data = (count < 5) ? 4'b0101 : 4'b1111;
endmodule


module counter_up_down (
    input         clk,
    input         reset,
    input         en,
    input         clear,
    input         mode,
    output [13:0] count,
    output [ 3:0] dot_data
);
    wire tick;

    clk_div_10hz U_Clk_Div_10Hz (
        .clk  (clk),
        .reset(reset),
        .tick (tick),
        .en   (en),
        .clear(clear)
    );

    counter U_Counter_Up_Down (
        .clk  (clk),
        .reset(reset),
        .tick (tick),
        .mode (mode),
        .en   (en),
        .clear(clear),
        .count(count)
    );

    comp_dot U_Comp_Dot (
        .count(count),
        .dot_data(dot_data)
    );
endmodule


module comp_dot (
    input  [13:0] count,
    output [ 3:0] dot_data
);
    assign dot_data = ((count % 10) < 5) ? 4'b1101 : 4'b1111;
endmodule


module counter (
    input         clk,
    input         reset,
    input         tick,
    input         mode,
    input         en,
    input         clear,
    output [13:0] count
);
    reg [$clog2(10000)-1:0] counter;

    assign count = counter;

    always @(posedge clk, posedge reset) begin
        if (reset) begin
            counter <= 0;
        end else begin
            if (clear) begin
                counter <= 0;
            end else begin
                if (en) begin
                    if (mode == 1'b0) begin
                        if (tick) begin
                            if (counter == 9999) begin
                                counter <= 0;
                            end else begin
                                counter <= counter + 1;
                            end
                        end
                    end else begin
                        if (tick) begin
                            if (counter == 0) begin
                                counter <= 9999;
                            end else begin
                                counter <= counter - 1;
                            end
                        end
                    end
                end
            end
        end
    end
endmodule

module clk_div_10hz (
    input  wire clk,
    input  wire reset,
    input  wire en,
    input  wire clear,
    output reg  tick
);
    reg [$clog2(10_000_000)-1:0] div_counter;

    always @(posedge clk, posedge reset) begin
        if (reset) begin
            div_counter <= 0;
            tick <= 1'b0;
        end else begin
            if (clear) begin
                div_counter <= 0;
                tick <= 1'b0;
            end
            else if (en) begin
                if (div_counter == 10_000_000 - 1) begin //10_000_000
                    div_counter <= 0;
                    tick <= 1'b1;
                end else begin
                    div_counter <= div_counter + 1;
                    tick <= 1'b0;
                end
            end else begin
                tick <= 1'b0;
               end
//            if (clear) begin
//                div_counter <= 0;
//                tick <= 1'b0;
//            end
        end
    end
endmodule

