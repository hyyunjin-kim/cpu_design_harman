`timescale 1ns / 1ps
module I2C_Master(
    input clk,
    input rst,
    input [7:0] tx_data,
    output tx_done,
    output ready,
    input start,
    input i2c_en,
    input stop,
    output SCL,
    inout SDA
    );


    localparam IDLE = 0, START0 = 1, START1 =2, DATA0 = 3, DATA1 = 4, DATA2 =5, DATA3 =6,
                ACK0 = 7, ACK1 = 8, ACK2 = 9, ACK3 = 10,
                HOLD = 11, STOP0 = 12, STOP1 = 13, UPDATA_DATA = 14, STOP_CAPT = 15;
    
    reg [3:0] state, next;

    reg [8:0] clk_count_reg, clk_count_next;
    reg [2:0] bit_count_reg, bit_count_next;
    reg scl_reg, scl_next;
    reg sda_reg, sda_next;
    reg [7:0] temp_tx_data_reg, temp_tx_data_next;

    reg tx_done_reg, tx_done_next;
    reg ready_reg, ready_next;
    reg i2c_mode_reg, i2c_mode_next;

    assign SCL = scl_reg;
    // assign SDA = sda_reg;   // SDA 선언이 두개이다.
    assign ready = ready_reg;

    assign SDA = (i2c_mode_reg) ? sda_reg : 1'bz;
    wire SDA_in;

    assign SDA_in = SDA;
    
    assign tx_done = tx_done_reg;

    always@(posedge clk, posedge rst) begin
        if(rst)begin
            state <= IDLE;
            clk_count_reg <= 0;
            bit_count_reg <= 0;
            scl_reg <= 1;
            sda_reg <= 1;
            temp_tx_data_reg <= 0;
            tx_done_reg <= 0;
            ready_reg <= 1;
            i2c_mode_reg <= 0;
        end else begin
            state <= next;
            clk_count_reg <= clk_count_next;
            bit_count_reg <= bit_count_next;
            scl_reg <= scl_next;
            sda_reg <= sda_next;
            temp_tx_data_reg <= temp_tx_data_next;
            tx_done_reg <= tx_done_next;
            ready_reg <= ready_next;
            i2c_mode_reg <= i2c_mode_next;
        end
    end

    always @(*) begin
        next = state;
        clk_count_next = clk_count_reg;
        bit_count_next = bit_count_reg;
        scl_next = scl_reg;
        sda_next = sda_reg;
        temp_tx_data_next = temp_tx_data_reg;
        tx_done_next = tx_done_reg;
        ready_next = ready_reg;
        i2c_mode_next = i2c_mode_reg;

        case (state)
            IDLE :  begin
                sda_next =1;
                scl_next = 1;
                ready_next = 1'b1;
                tx_done_next = 1'b0;
                i2c_mode_next = 1'b1;
                if(start) begin
                    next = START0;
                    temp_tx_data_next = tx_data;
                    ready_next = 1'b0;
             end
            end
            START0 : begin
                sda_next = 0;
                scl_next = 1;
                if(clk_count_reg == 499) begin
                    clk_count_next = 0;
                    next = START1;
                end else begin
                    clk_count_next = clk_count_reg + 1;
                end
            end
            START1 : begin
                sda_next = 0;
                scl_next = 0;
                if(clk_count_reg == 499) begin
                    clk_count_next = 0;
                    next = DATA0;
                end else begin
                    clk_count_next = clk_count_reg + 1;
                end
            end
            UPDATA_DATA:begin
                if(stop) begin
                    next = STOP0;
                end else begin
                    temp_tx_data_next = tx_data;
                    next = DATA0;
                end
            end
            DATA0 : begin
                tx_done_next = 1'b0;
                sda_next = temp_tx_data_reg[7];
                scl_next = 0;
                if(clk_count_reg == 249) begin
                    clk_count_next = 0;
                    next = DATA1;
                end else begin
                    clk_count_next = clk_count_reg + 1;
                end
            end
            DATA1 : begin
                sda_next = temp_tx_data_reg[7];
                scl_next = 1;
                if(clk_count_reg == 249) begin
                    clk_count_next = 0;
                    next = DATA2;
                end else begin
                    clk_count_next = clk_count_reg + 1;
                end
            end
            DATA2 : begin
                sda_next = temp_tx_data_reg[7];
                scl_next = 1;
                if(clk_count_reg == 249) begin
                    clk_count_next = 0;
                    next = DATA3;
                end else begin
                    clk_count_next = clk_count_reg + 1;
                end
            end           
            DATA3 : begin
                sda_next = temp_tx_data_reg[7];
                scl_next = 0;
                if(clk_count_reg == 249) begin
                    clk_count_next = 0;
                    if(bit_count_reg == 7) begin
                        next = ACK0;
                        bit_count_next = 0;
                    end else begin
                        bit_count_next = bit_count_reg + 1;
                        next = DATA0;
                        temp_tx_data_next = {temp_tx_data_reg[6:0],1'b0};
                    end
                end else begin
                    clk_count_next = clk_count_reg + 1;
                end
            end
            ACK0: begin
                i2c_mode_next = 1'b0;
                scl_next = 0;
                // if(SDA == 0) begin
                    if(clk_count_reg == 249) begin
                        next = ACK1;
                        clk_count_next = 0;
                    end else begin
                        clk_count_next = clk_count_reg + 1;
                    end
                // end
            end
            ACK1: begin
                i2c_mode_next = 1'b0;
                scl_next = 1;
                // if(SDA == 0) begin
                    if(clk_count_reg == 249) begin
                        next = ACK2;
                        clk_count_next = 0;
                    end else begin
                        clk_count_next = clk_count_reg + 1;
                    end
                // end
            end
            ACK2: begin
                i2c_mode_next = 1'b0;
                scl_next = 1;
                // if(SDA == 0) begin
                    if(clk_count_reg == 249) begin
                        next = ACK3;
                        clk_count_next = 0;
                    end else begin
                        clk_count_next = clk_count_reg + 1;
                    end
                // end
            end
            ACK3: begin
                i2c_mode_next = 1'b0;
                scl_next = 0;
                // if(SDA == 0) begin
                    if(clk_count_reg == 249) begin
                        next = HOLD;
                        clk_count_next = 0;
                        i2c_mode_next = 1'b1;
                    end else begin
                        clk_count_next = clk_count_reg + 1;
                    end
                // end
            end

            HOLD : begin
                i2c_mode_next = 1'b1;
                tx_done_next = 1'b1;
                if(stop) begin
                    next = STOP0;
                end else begin
                    next = STOP_CAPT;
                end
            end

            STOP_CAPT : begin
                if(stop) begin
                    next = STOP0;
                end else begin
                    next = UPDATA_DATA;
                end
            end

            STOP0 : begin
                tx_done_next = 1'b0;
                sda_next = 0;
                scl_next = 1;
                if(clk_count_reg == 499) begin
                    clk_count_next = 0;
                    next = STOP1;
                end else begin
                    clk_count_next = clk_count_reg + 1;
                end
            end
            STOP1 : begin
                sda_next = 1;
                scl_next = 1;
                if(clk_count_reg == 499) begin
                    clk_count_next = 0;
                    next = IDLE;
                end else begin
                    clk_count_next = clk_count_reg + 1;
                end
            end
        endcase
    end

endmodule
