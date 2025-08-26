`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2025/04/01 14:28:19
// Design Name: 
// Module Name: fnd_controller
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


module fnd_controller(
    input clk, rst,
    input [13:0] fndDATA,
    output [7:0] fnd_font,
    output [3:0] fnd_comm
);

    wire w_tick;
    wire [2:0] w_digit_sel;
    wire [3:0] w_digit_1, w_digit_10, w_digit_100, w_digit_1000;
    wire [3:0] w_bcd;
    wire [3:0] w_dot;

    clk_div_1khz Uclk_div_1khz(
        .clk(clk), .rst(rst), .tick(w_tick)
    );
    counter_8 U_counter_8(
        .clk(clk), .rst(rst), .tick(w_tick), .count(w_digit_sel)
    );
    decoder_3x8 Udecoder_3x8(
        .x(w_digit_sel), .y(fnd_comm)
    );
    digitSplitter U_digitSplitter(
        .fndDATA(fndDATA), .digit_1(w_digit_1), .digit_10(w_digit_10), 
        .digit_100(w_digit_100), .digit_1000(w_digit_1000)
    );
    mux_8x3 U_mux_8x3(
        .sel(w_digit_sel), .x0(w_digit_1), .x1(w_digit_10), .x2(w_digit_100), .x3(w_digit_1000),
        .x4(4'hF), .x5(w_dot), .x6(4'hF), .x7(4'hF), .y(w_bcd)
    );
    bcdtoseg U_bcdtoseg(
        .bcd(w_bcd), .seg(fnd_font)
    );
    dot_blink U_dot_blink(
        .clk(w_tick), .dot(w_dot)
    );
endmodule

module clk_div_1khz (
    input clk,
    input rst,
    output reg tick
);  
    reg [$clog2(100_000)-1 : 0] div_counter;

    always @(posedge clk, posedge rst) begin
        if(rst) begin
            div_counter <= 0;
            tick <= 0;
        end
        else begin
            if(div_counter == 100_000-1) begin
                div_counter <= 0;
                tick <= 1;
            end
            else begin
                div_counter <= div_counter + 1;
                tick <= 0;
            end
        end
    end
endmodule

module counter_8 (
    input clk,
    input rst,
    input tick,
    output reg [2:0] count
);
    always @(posedge clk, posedge rst) begin
        if(rst) begin
            count <= 0;
        end else begin
            if(tick) begin
            count <= count + 1;
            end
        end
    end
endmodule

module decoder_3x8 (
    input [2:0] x,
    output reg [3:0] y
);

    always @(*) begin
        case (x)
           3'b000 : y=4'b1110;
           3'b001 : y=4'b1101;
           3'b010 : y=4'b1011;
           3'b011 : y=4'b0111;
           3'b100 : y=4'b1110;
           3'b101 : y=4'b1101;
           3'b110 : y=4'b1011;
           3'b111 : y=4'b0111;  
        endcase
    end
endmodule

module digitSplitter (
    input [13:0] fndDATA,
    output [3:0] digit_1,
    output [3:0] digit_10,
    output [3:0] digit_100,
    output [3:0] digit_1000
);
    assign digit_1 = fndDATA % 10;
    assign digit_10 = fndDATA /10 % 10;
    assign digit_100 = fndDATA /100 % 10;
    assign digit_1000 = fndDATA /1000 % 10;
endmodule

module mux_8x3 (
    input [2:0] sel,
    input [3:0] x0,
    input [3:0] x1,
    input [3:0] x2,
    input [3:0] x3,
    input [3:0] x4,
    input [3:0] x5,
    input [3:0] x6,
    input [3:0] x7,
    output reg [3:0] y
);
    always @(*) begin
        case (sel)
            3'b000 : y=x0;
            3'b001 : y=x1;
            3'b010 : y=x2;
            3'b011 : y=x3;
            3'b100 : y=x4;
            3'b101 : y=x5;
            3'b110 : y=x6;
            3'b111 : y=x7;  
        endcase
    end
endmodule

module bcdtoseg(
    input [3:0] bcd,
    output reg [7:0] seg
);
    always @(bcd) begin 
        case(bcd) 
        4'h0: seg = 8'hc0; 
        4'h1: seg = 8'hF9;
        4'h2: seg = 8'hA4;
        4'h3: seg = 8'hB0;
        4'h4: seg = 8'h99;
        4'h5: seg = 8'h92;
        4'h6: seg = 8'h82;
        4'h7: seg = 8'hf8;
        4'h8: seg = 8'h80;
        4'h9: seg = 8'h90;
        4'hA: seg = 8'h88;
        4'hB: seg = 8'h83;
        4'hC: seg = 8'hc6;
        4'hD: seg = 8'ha1;
        4'hE: seg = 8'h7f;  // dot display
        4'hF: seg = 8'hff;  // segment off
        default: seg = 8'hff;
        endcase
    end
endmodule

module dot_blink (
    input clk,
    output reg [3:0]dot
);
    reg [$clog2(1000)-1:0]counter;

    always @(posedge clk) begin
        if(counter == 1000) begin
            counter <= 0;
        end
        else if(counter <500) begin
            dot <= 4'hF;
        end else begin
            dot <= 4'hE;
        end
        counter <= counter +1;
        end
      
endmodule