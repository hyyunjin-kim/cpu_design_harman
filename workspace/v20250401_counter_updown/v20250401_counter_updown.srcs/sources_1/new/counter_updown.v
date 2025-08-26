`timescale 1ns / 1ps

module top_counter_updown (
    input clk,
    input rst,
    input mode,
    output [7:0] fnd_font,
    output [3:0] fnd_comm
);  
    wire [13:0] w_fnd_data;
    counter_updown U_counter_updown(
        .clk(clk), .rst(rst), .mode(mode), .count(w_fnd_data)
    );
    fnd_controller U_fnd_controller(
        .clk(clk), .rst(rst), .fndDATA(w_fnd_data), .fnd_font(fnd_font), .fnd_comm(fnd_comm)
    );
endmodule


module counter_updown(
    input clk, rst, mode,
    output [13:0] count
    );
    clk_div_10hz U_clk_div_10hz (
        .clk(clk), .rst(rst), .tick(tick)
    );
    counter U_counter(
        .clk(clk), .rst(rst), .tick(tick), .mode(mode), .count(count)
    );
endmodule

module counter (
    input clk,
    input rst,
    input tick,
    input mode,
    output [13:0] count
);
    reg [13:0] counter;
    assign count = counter;

    always @(posedge clk, posedge rst) begin
        if(rst) begin
            counter <= 0;
        end
        else begin
            if (tick) begin
                if (mode) begin
                    if(counter == 9999) begin
                        counter <= 0;
                    end else begin
                        counter <= counter + 1;
                    end
                end else begin
                    if(counter == 0) begin
                    counter <= 9999;
                end else begin
                    counter <= counter - 1;
                end
                end
            end
        end
    end
    
endmodule
module clk_div_10hz (
    input clk,
    input rst,
    output reg tick
);
    reg [$clog2(10_000_000)-1:0] div_counter;

    always @(posedge clk, posedge rst) begin
        if(rst) begin
            div_counter <= 0;
            tick <= 1'b0;
        end
        else begin
            if(div_counter == 10_000_000 - 1) begin
                div_counter <= 0;
                tick <= 1'b1;
            end
            else begin
                div_counter <= div_counter + 1;
                tick <= 1'b0;
            end
        end
    end
endmodule