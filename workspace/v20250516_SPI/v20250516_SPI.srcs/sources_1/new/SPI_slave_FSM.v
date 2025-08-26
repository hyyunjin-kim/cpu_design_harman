`timescale 1ns / 1ps

module SPI_slave_FSM(
    input clk,
    input rst,
    input [7:0] data,
    input done,
    input cs,
    output [13:0] fnd_data
    );

    parameter IDLE = 1, L_BYTE = 2, H_BYTE =3;

    reg [1:0] state, next;
    reg [13:0] fnd_data_reg, fnd_data_next;

    assign fnd_data = fnd_data_reg;

    always @(posedge clk, posedge rst) begin
        if(rst) begin
            state <= IDLE;
            fnd_data_reg <= 0;
        end else begin
            state <= next;
            fnd_data_reg <= fnd_data_next;
        end
    end

    always @(*) begin
        next = state;
        fnd_data_next = fnd_data_reg;

        case (state) 
            IDLE : begin
                fnd_data_next = fnd_data_reg;
                if(cs == 0) begin
                    next = L_BYTE;
                end
            end
            L_BYTE : begin
                if(done == 1) begin
                    fnd_data_next[7:0] = data;
                    next = H_BYTE;
                end
            end
            H_BYTE : begin
                if(done == 1) begin
                    fnd_data_next[13:8] = data;
                    next = IDLE;
                end
            end
        endcase        
    end
endmodule
