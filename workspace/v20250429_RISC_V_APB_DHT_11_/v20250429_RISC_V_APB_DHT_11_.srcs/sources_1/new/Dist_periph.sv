`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2025/05/08 16:45:54
// Design Name: 
// Module Name: Dist_periph
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module Dist_periph(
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
    //export signals
    output logic        sensor_trigger,
    input  logic        sensor_signal
);

    logic start_trigger;
    logic [11:0] distance;

    APB_SlaveIntf_dist U_APB_SlaveIntf_dist (.*);

    dist_sensor_cu U_dist_sensor_cu (
        .clk(PCLK),
        .reset(PRESET),
        .start_trigger(start_trigger),
        .sensor_signal(sensor_signal),
        .sensor_trigger(sensor_trigger),
        .distance(distance)
    );
endmodule

module APB_SlaveIntf_dist (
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
    output logic        start_trigger,
    input  logic [11:0] distance

);
    logic [31:0] slv_reg0, slv_reg1;
    assign start_trigger  = slv_reg0[0];
    assign slv_reg1[11:0] = distance;

    always_ff @(posedge PCLK, posedge PRESET) begin
        if (PRESET) begin
            slv_reg0 <= 0;
            //slv_reg1 <= 0;
        end else begin
            if (PSEL && PENABLE) begin
                PREADY <= 1'b1;
                if (PWRITE) begin
                    case (PADDR[3:2])
                        2'd0: slv_reg0 <= PWDATA;
                        2'd1: ;  //slv_reg1 <= PWDATA;
                    endcase
                end else begin
                    PRDATA <= 32'bx;
                    case (PADDR[3:2])
                        2'd0: PRDATA <= slv_reg0;
                        2'd1: PRDATA <= slv_reg1;
                    endcase
                end
            end else begin
                PREADY <= 1'b0;
            end
        end
    end

endmodule


module dist_sensor_cu (
    input clk,
    input reset,
    input start_trigger,
    input sensor_signal,
    output reg sensor_trigger,
    output [11:0] distance
);
    wire w_tick;
    wire [11:0] w_dist;

    us_tick_gen #(
        .HZ(100_000)
    ) U_us_tick_gen (
        .clk  (clk),
        .reset(reset),
        .tick (w_tick)
    );

    reg  start_dist_cal;
    wire dist_cal_done;
    dist_cal U_dist_cal (
        .clk(clk),
        .reset(reset),
        .start(start_dist_cal),
        .tick(w_tick),
        .signal(sensor_signal),
        .done(dist_cal_done),
        .dist_(w_dist)
    );

    localparam IDLE = 3'b000, SEND_TRIGGER = 3'b001, ACTIVATE_DIST_CAL = 3'b010, WAIT_DIST_CAL = 3'b011, DONE = 3'b100;
    reg [2:0] state, next_state;
    reg [$clog2(600_000)-1:0] tick_count_reg, tick_count_next;
    reg [11:0] distance_reg, distance_next;

    assign distance = distance_reg;

    always @(posedge clk, posedge reset) begin
        if (reset) begin
            state <= IDLE;
            tick_count_reg <= 0;
            distance_reg <= 0;
        end else begin
            state <= next_state;
            tick_count_reg <= tick_count_next;
            distance_reg <= distance_next;
        end
    end

    always @(*) begin
        sensor_trigger  = 0;
        start_dist_cal  = 0;
        distance_next   = distance_reg;
        tick_count_next = tick_count_reg;
        case (state)
            IDLE: begin
                if (start_trigger) begin
                    next_state = SEND_TRIGGER;
                    tick_count_next = 0;
                end else begin
                    next_state = IDLE;
                    tick_count_next = 0;
                end
            end
            SEND_TRIGGER: begin
                if (w_tick) begin
                    if (tick_count_reg == 10) begin
                        sensor_trigger = 0;
                        next_state = ACTIVATE_DIST_CAL;
                        tick_count_next = 0;
                    end else begin
                        sensor_trigger = 1;
                        next_state = SEND_TRIGGER;
                        tick_count_next = tick_count_reg + 1;
                    end
                end else begin
                    sensor_trigger = 1;
                    next_state = SEND_TRIGGER;
                    tick_count_next = tick_count_reg;
                end
            end
            ACTIVATE_DIST_CAL: begin
                start_dist_cal = 1;
                next_state = WAIT_DIST_CAL;
            end
            WAIT_DIST_CAL: begin
                if (dist_cal_done == 1) begin
                    next_state = DONE;
                    distance_next = w_dist;
                end else begin
                    next_state = WAIT_DIST_CAL;
                end
            end
            DONE: begin
                if (w_tick) begin
                    if (tick_count_reg == 600_000 - 1) begin  // 60ms = 600_000us
                        next_state = IDLE;
                        tick_count_next = 0;
                    end else begin
                        next_state = DONE;
                        tick_count_next = tick_count_reg + 1;
                    end
                end else begin
                    next_state = DONE;
                    tick_count_next = tick_count_reg;
                end
            end
            default: begin
                sensor_trigger = 0;
                start_dist_cal = 0;
                distance_next = distance_reg;
                next_state = IDLE;
            end
        endcase
    end
endmodule

module dist_cal (
    input logic clk,
    input logic reset,
    input logic start,
    input logic tick,
    input logic signal,
    output logic done,
    output logic [11:0] dist_
);

    localparam IDLE = 2'b00, WAIT_FOR_HIGH = 2'b01, WAIT_FOR_LOW = 2'b10, DONE = 2'b11;
    reg [1:0] state, next_state;
    reg [$clog2(23200)-1:0] count_high_reg, count_high_next;  // ~4m 23200
    reg [11:0] dist_reg, dist_next;
    assign dist_ = dist_reg;

    always @(posedge clk, posedge reset) begin
        if (reset) begin
            state <= 0;
            count_high_reg <= 0;
            dist_reg <= 0;
        end else begin
            state <= next_state;
            count_high_reg <= count_high_next;
            dist_reg <= dist_next;
        end
    end

    always @(*) begin
        count_high_next = count_high_reg;
        done = 0;
        dist_next = dist_reg;
        case (state)
            IDLE: begin
                if (start) begin
                    next_state = WAIT_FOR_HIGH;
                end else begin
                    next_state = IDLE;
                end
            end
            WAIT_FOR_HIGH: begin
                if (signal) begin
                    next_state = WAIT_FOR_LOW;
                    count_high_next = 0;
                end else begin
                    next_state = WAIT_FOR_HIGH;
                    count_high_next = 0;
                end
            end
            WAIT_FOR_LOW: begin
                if (tick) begin
                    if (signal) begin
                        if (count_high_reg == 23200 - 1) begin
                            next_state = DONE;
                            dist_next  = count_high_reg / 58;
                        end else begin
                            count_high_next = count_high_reg + 1;
                            next_state = WAIT_FOR_LOW;
                        end
                    end else begin
                        next_state = DONE;
                        dist_next  = count_high_reg / 58;
                    end
                end else begin
                    next_state = WAIT_FOR_LOW;
                    count_high_next = count_high_reg;
                end
            end
            DONE: begin
                if (tick) begin
                    dist_next = count_high_reg / 58;
                    done = 1;
                    next_state = IDLE;
                end else begin
                    dist_next = count_high_reg / 58;
                    done = 1;
                    next_state = DONE;
                end
            end
            default: begin
                count_high_next = 0;
                done = 0;
                next_state = 0;
            end
        endcase
    end

endmodule

module us_tick_gen #(
    parameter HZ = 100_000
) (
    input clk,
    input reset,
    output reg tick
);

    parameter count_num = 10_000_000 / HZ;
    reg [$clog2(count_num)-1:0] count_reg;
    always @(posedge clk, posedge reset) begin
        if (reset) begin
            count_reg <= 0;
            tick <= 0;
        end else begin
            if (count_reg == count_num - 1) begin
                count_reg <= 0;
                tick <= 1;
            end else begin
                count_reg <= count_reg + 1;
                tick <= 0;
            end
        end
    end
endmodule
