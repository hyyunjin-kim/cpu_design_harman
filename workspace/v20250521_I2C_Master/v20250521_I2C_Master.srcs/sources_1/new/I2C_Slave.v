`timescale 1ns / 1ps

module I2C_Slave (
    input clk,
    input rst,
    input SCL,
    inout SDA,
    output [7:0] led
);

    localparam ADDR = 7'h04;

    localparam IDLE = 0, START0 = 1, ADDR0 =2, ADDR_WAIT= 3,
                DECISION = 4, DATA0=5, DATA_WAIT = 6, ACK0=7, HOLD=8, STOP0=9, WAIT = 10;

    reg [3:0] state, next;
    reg [2:0] bit_count_reg, bit_count_next;
    reg [10:0] clk_count_next, clk_count_reg;
    reg [7:0] temp_data_reg, temp_data_next;
    reg [7:0] temp_addr_reg, temp_addr_next;
    reg sda_reg, sda_next;
    reg hold_count_next , hold_count_reg;

    reg [7:0] output_reg, output_next;
    assign led = output_reg;

    reg i2c_mode_reg, i2c_mode_next;
    assign SDA = i2c_mode_reg ? sda_reg : 1'bz;

    reg SCL_prev;
    wire scl_rising = (SCL && !SCL_prev);
    wire scl_falling = (!SCL && SCL_prev);

    wire SDA_in = SDA;
    reg SDA_prev;
    wire sda_falling = (SDA_prev && !SDA_in);
    

    always @(posedge clk, posedge rst) begin
        if (rst) begin
            state         <= IDLE;
            bit_count_reg <= 0;
            clk_count_reg <= 0;
            temp_data_reg <= 0;
            temp_addr_reg <= 0;
            sda_reg       <= 0;
            output_reg    <= 0;
            i2c_mode_reg  <= 0;
            SCL_prev <= 1;
            hold_count_reg<= 0;
        end else begin
            state         <= next;
            bit_count_reg <= bit_count_next;
            clk_count_reg <= clk_count_next;
            temp_data_reg <= temp_data_next;
            temp_addr_reg <= temp_addr_next;
            sda_reg       <= sda_next;
            output_reg    <= output_next;
            i2c_mode_reg  <= i2c_mode_next;
            SCL_prev <= SCL;
            hold_count_reg <= hold_count_next;
            SDA_prev <= SDA_in;
        end
    end

    always @(*) begin
        next           = state;
        bit_count_next = bit_count_reg;
        clk_count_next = clk_count_reg;
        temp_addr_next = temp_addr_reg;
        temp_data_next = temp_data_reg;
        sda_next       = sda_reg;
        output_next    = output_reg;
        i2c_mode_next  = i2c_mode_reg;
        hold_count_next = hold_count_reg;
        case (state)
            IDLE: begin
                i2c_mode_next = 1'b0;
                if (SCL == 1'b1 && sda_falling) begin //SCL == 1'b1 && SDA == 1'b0 
                    next = START0;
                end
            end
            START0: begin
                if (SCL == 1'b0 && SDA == 1'b0) begin
                    next = ADDR0;
                end
            end
            ADDR0: begin
                if (scl_rising) begin
                    temp_addr_next = {temp_addr_reg[6:0], SDA};
                    next = ADDR_WAIT;
                end
            end
            ADDR_WAIT: begin
                if (scl_falling) begin
                    if (bit_count_reg == 7) begin
                        next = DECISION;
                        bit_count_next = 0;
                    end else begin
                        bit_count_next = bit_count_reg + 1;
                        next = ADDR0;
                    end
                end
            end
            // WAIT: begin
            //     if (scl_falling) begin
            //         next = ADDR_WAIT;
            //     end
            // end
            DECISION: begin
                i2c_mode_next = 1'b0;
                if (temp_addr_reg[7:1] == ADDR) begin
                    if (temp_addr_reg[0] == 1'b0) begin
                        if(clk_count_reg == 249) begin
                            clk_count_next = 0;
                            next = ACK0;
                        end else begin
                            clk_count_next = clk_count_reg + 1;
                        end
                    end
                end
            end
            DATA0: begin
                if (scl_rising) begin
                    temp_data_next = {temp_data_reg[6:0], SDA};
                    next = DATA_WAIT;
                end
            end
            DATA_WAIT: begin
                if (scl_falling) begin
                    if (bit_count_reg == 7) begin
                        next = WAIT;
                        bit_count_next = 0;
                        i2c_mode_next = 1'b0;
                    end else begin
                        bit_count_next = bit_count_reg + 1;
                        next = DATA0;
                    end
                end
            end
            WAIT : begin
                if(clk_count_reg == 249) begin
                    next = ACK0;
                    clk_count_next = 0;
                end else begin
                    clk_count_next = clk_count_reg + 1;
                end
            end
            ACK0: begin
                i2c_mode_next = 1'b1;
                sda_next = 1'b0;   // ack 신호는 0으로 준다.
                if (clk_count_reg == 999) begin
                        next = HOLD;
                        clk_count_next = 0;
                    end else begin
                        clk_count_next = clk_count_reg + 1;
                    end
            end


            HOLD: begin
                i2c_mode_next = 1'b0;
                hold_count_next = hold_count_reg + 1;
                    if (hold_count_reg == 1) begin //SCL == 1'b1 && SDA == 1'b1
                        next = STOP0;
                    end else begin
                        next = DATA0;
                    end
                output_next = temp_data_reg;
            end

            STOP0: begin
                next = IDLE;
            end
        endcase
    end
endmodule