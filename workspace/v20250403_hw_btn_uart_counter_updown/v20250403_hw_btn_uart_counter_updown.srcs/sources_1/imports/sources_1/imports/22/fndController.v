`timescale 1ns / 1ps

module fndController (
    input         clk,
    input         reset,
    input version,
    input  [13:0] fndData,
    input  [ 3:0] fndDot,
    output [ 3:0] fndCom,
    output [ 7:0] fndFont
);

    wire tick, fndDp;
    wire [1:0] digit_sel;
    wire [3:0] digit_1, digit_10, digit_100, digit_1000, digit;
    wire [3:0] st_digit_1, st_digit_10, st_digit_100, st_digit_1000;
    wire [3:0] ct_digit_1, ct_digit_10, ct_digit_100, ct_digit_1000;
    wire [7:0] fndSegData;

    wire [5:0] time_sec;
    wire [3:0] time_msec, time_min;

    assign fndFont = {fndDp, fndSegData[6:0]};

    clk_div_1khz U_Clk_Div_1Khz (
        .clk  (clk),
        .reset(reset),
        .tick (tick)
    );

    version_sel U_Version_Sel(
        .version(version),
        .time_data(fndData),
        .time_msec(time_msec),
        .time_sec(time_sec),
        .time_min(time_min)
    );

    counter_2bit U_Conter_2big (
        .clk  (clk),
        .reset(reset),
        .tick (tick),
        .count(digit_sel)
    );

    decoder_2x4 U_Dec_2x4 (
        .x(digit_sel),
        .y(fndCom)
    );

    digitSplitter_sec U_Digit_Splitter_Sec (
        .fndData(time_sec),
        .digit_1(st_digit_1),
        .digit_10(st_digit_10),
        .digit_100(st_digit_100),
        .digit_1000(st_digit_1000)
    );

    digitSplitter U_Digit_Splitter (
        .fndData(fndData),
        .digit_1(ct_digit_1),
        .digit_10(ct_digit_10),
        .digit_100(ct_digit_100),
        .digit_1000(ct_digit_1000)
    );

    mux_8x4 U_Mux_8x4(
        .st1(time_msec), .st10(st_digit_1), .st100(st_digit_10), .st1000(time_min),
        .ct1(ct_digit_1), .ct10(ct_digit_10), .ct100(ct_digit_100), .ct1000(ct_digit_1000),
        .version(version),
        .digit_1(digit_1), .digit_10(digit_10), .digit_100(digit_100), .digit_1000(digit_1000)
    );

    mux_4x1 U_Mux_4x1 (
        .sel(digit_sel),
        .x0 (digit_1),
        .x1 (digit_10),
        .x2 (digit_100),
        .x3 (digit_1000),
        .y  (digit)
    );

    BCDtoSEG_decoder U_BCDtoSEG (
        .bcd(digit),
        .seg(fndSegData)
    );

    mux_4x1_1bit U_Mux_4x1_1bit (
        .sel(digit_sel),
        .x  (fndDot),
        .y  (fndDp)
    );
endmodule

module version_sel (
    input version,
    input [13:0] time_data,
    output reg [3:0] time_msec,
    output reg [5:0] time_sec,
    output reg [3:0] time_min
);
    always@(*) begin
        if(version == 1'b1) begin 
            time_msec = time_data[13:10];
            time_sec = time_data[9:4];
            time_min = time_data[3:0];
        end
    end

endmodule


module mux_4x1_1bit (
    input      [1:0] sel,
    input      [3:0] x,
    output reg       y
);

    always @(*) begin
        y = 1'b1;
        case (sel)
            2'b00: y = x[0];
            2'b01: y = x[1];
            2'b10: y = x[2];
            2'b11: y = x[3];
        endcase
    end
endmodule

module clk_div_1khz (
    input clk,
    input reset,
    output reg tick
);
    reg [$clog2(100_000)-1 : 0] div_counter;

    always @(posedge clk, posedge reset) begin
        if (reset) begin
            div_counter <= 0;
            tick <= 1'b0;
        end else begin
            if (div_counter == 100_000 - 1) begin
                div_counter <= 0;
                tick <= 1'b1;
            end else begin
                div_counter <= div_counter + 1;
                tick <= 1'b0;
            end
        end
    end
endmodule

module counter_2bit (
    input            clk,
    input            reset,
    input            tick,
    output reg [1:0] count
);
    always @(posedge clk, posedge reset) begin
        if (reset) begin
            count <= 0;
        end else begin
            if (tick) begin
                count <= count + 1;
            end
        end
    end
endmodule

module decoder_2x4 (
    input      [1:0] x,
    output reg [3:0] y
);
    always @(*) begin
        y = 4'b1111;
        case (x)
            2'b00: y = 4'b1110;
            2'b01: y = 4'b1101;
            2'b10: y = 4'b1011;
            2'b11: y = 4'b0111;
        endcase
    end
endmodule


module mux_8x4 (
    input [3:0] st1, st10, st100, st1000,
    input [3:0] ct1, ct10, ct100, ct1000,
    input version,
    output reg [3:0] digit_1, digit_10, digit_100, digit_1000
);
    always @(*) begin
    case(version)
        1'b0: begin
             digit_1 = ct1;
             digit_10 = ct10;
             digit_100 = ct100;
             digit_1000 = ct1000;
        end
        
        1'b1: begin
             digit_1 = st1;
             digit_10 = st10;
             digit_100 = st100;
             digit_1000 = st1000;
        end
    endcase
    end

endmodule

module digitSplitter (
    input  [13:0] fndData,
    output [ 3:0] digit_1,
    output [ 3:0] digit_10,
    output [ 3:0] digit_100,
    output [ 3:0] digit_1000
);
    assign digit_1    = fndData % 10;
    assign digit_10   = fndData / 10 % 10;
    assign digit_100  = fndData / 100 % 10;
    assign digit_1000 = fndData / 1000 % 10;
endmodule


module digitSplitter_sec (
    input  [5:0] fndData,
    output [ 3:0] digit_1,
    output [ 3:0] digit_10,
    output [ 3:0] digit_100,
    output [ 3:0] digit_1000
);
    assign digit_1    = fndData % 10;
    assign digit_10   = fndData / 10 % 10;
    assign digit_100  = fndData / 100 % 10;
    assign digit_1000 = fndData / 1000 % 10;
endmodule


module mux_4x1 (
    input      [1:0] sel,
    input      [3:0] x0,
    input      [3:0] x1,
    input      [3:0] x2,
    input      [3:0] x3,
    output reg [3:0] y
);
    always @(*) begin
        y = 4'b0000;
        case (sel)
            2'b00: y = x0;
            2'b01: y = x1;
            2'b10: y = x2;
            2'b11: y = x3;
        endcase
    end
endmodule

module BCDtoSEG_decoder (
    input      [3:0] bcd,
    output reg [7:0] seg
);
    always @(bcd) begin
        case (bcd)
            4'h0: seg = 8'hc0;
            4'h1: seg = 8'hf9;
            4'h2: seg = 8'ha4;
            4'h3: seg = 8'hb0;
            4'h4: seg = 8'h99;
            4'h5: seg = 8'h92;
            4'h6: seg = 8'h82;
            4'h7: seg = 8'hf8;
            4'h8: seg = 8'h80;
            4'h9: seg = 8'h90;
            4'ha: seg = 8'h88;
            4'hb: seg = 8'h83;
            4'hc: seg = 8'hc6;
            4'hd: seg = 8'ha1;
            4'he: seg = 8'h86;
            4'hf: seg = 8'h8e;
            default: seg = 8'hff;
        endcase
    end
endmodule