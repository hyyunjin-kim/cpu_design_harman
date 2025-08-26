`timescale 1ns / 1ps


module btn_debounce(
    input clk, reset,
    input i_btn,
    output o_btn
    );

    // shift register
    reg [7:0] q_reg, q_next;

    reg edge_detect;

    wire btn_debounce;


    // 1khz clk, state // 1khz --> 100M
    reg [$clog2(100_000)-1:0] counter_reg, counter_next;
        reg r_1khz;
        always @(posedge clk, posedge reset) begin
            if (reset) begin
                counter_reg <= 0;
            end else begin
                counter_reg <= counter_next;
            end
        end
        // next
        always @(*) begin  // 100_000_000 = 100M
            counter_next = counter_reg;
            r_1khz = 0;
            if (counter_reg == 100_000) begin
                counter_next = 0; // 珥덇린 솕  빐二쇨린
                r_1khz = 1'b1;
            end else begin // 1khz 1tick.
                //  떎 쓬踰  移댁슫 듃  뿉 뒗  쁽 옱 移댁슫 듃 媛믪뿉 1 쓣  뜑 빐 씪
                counter_next = counter_reg + 1;
                r_1khz = 1'b0; 
            end
        end

        // state logic , shift register
        always @(posedge r_1khz, posedge reset) begin
            if (reset) begin
                q_reg <= 0;
            end else begin
                q_reg <= q_next;
            end
        end


    // next
    always @(i_btn, r_1khz) begin   // evnet i_btn, r_1khz
        // q_reg  쁽 옱 쓽  긽 쐞 7鍮꾪듃瑜  
        //  떎 쓬 shift register 쓽  븯 쐞 7鍮꾪듃(6:1) 뿉  꽔怨 , 
        // 理쒖긽 뿉 뒗 i_btn 쓣  꽔 뼱 씪
        q_next = {i_btn, q_reg[7:1]}; // 8shift  룞 옉  꽕紐  //  걹 뿉 嫄   솢  븯 굹 踰꾨━吏 
    end

    // 8 input AND
    assign btn_debounce = &q_reg;

    // edge_detector , 100MHz //  뿣吏  寃 異 
    // F.F 씠  븯 굹  븘 슂 븿
    always @ (posedge clk, posedge reset) begin
        if (reset) begin
            edge_detect <= 0;
        end else begin 
            edge_detect <= btn_debounce;
        end
    end

    // 理쒖쥌 異쒕젰
    assign o_btn = btn_debounce & (~edge_detect);



endmodule
