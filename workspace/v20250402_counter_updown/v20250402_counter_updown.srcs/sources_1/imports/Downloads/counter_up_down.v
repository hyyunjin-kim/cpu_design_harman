`timescale 1ns / 1ps

module top_counter_up_down (
    input        clk,
    input        reset,
    input        sw_mode,
    input        sw_run_stop,
    input        sw_clear,
    //input [2:0] sw,
    output [3:0] fndCom,
    output [7:0] fndFont
);
    wire [13:0] fndData;
    wire [3:0] fndDot;
    wire en, clear, mode;


    control_unit U_Controlunit(
        .clk(clk),
        .reset(reset),
        .sw_mode(sw_mode),
        .sw_run_stop(sw_run_stop),
        .sw_clear(sw_clear),
        .en(en),
        .clear(clear),
        .mode(mode)
);
    
    counter_up_down U_Counter (
        .clk  (clk),
        .reset(reset),
        .mode (mode),
        .en(en),
        .clear(clear),
        // .sw(sw),
        .count(fndData),
        .dot_data(fndDot)
    );

    fndController U_FndController (
        .clk(clk),
        .reset(reset),
        .fndData(fndData),
        .fndDot(fndDot),
        .fndCom(fndCom),
        .fndFont(fndFont)
    );

endmodule

module counter_up_down (
    input         clk,
    input         reset,
    input         mode,
    input         en,
    input         clear,
    // input [2:0] sw,
    output [13:0] count,
    output [3:0] dot_data
);
    wire tick;
   // wire mode, run_stop, clear;

    clk_div_10hz U_Clk_Div_10Hz (
        .clk  (clk),
        .reset(reset),
        .tick (tick),
        .en(en),
        .clear(clear)
    );

    counter U_Counter_Up_Down (
        .clk  (clk),
        .reset(reset),
//        .en(en),
        .tick (tick),
        .count(count),
        .mode (mode),
        .clear(clear)
    );

    comp_dot U_Comp_dot(
        .count(count),
        .dot_data(dot_data)
    );


    // counter_CU U_Counter_CU(
    //     .clk(clk), 
    //     .reset(reset),
    //     .sw_run_stop(sw[1]),
    //     .sw_clear(sw[2]), 
    //     .run_stop(run_stop), 
    //     .clear(clear)
    // );


endmodule

module control_unit (
    input clk,
    input reset,
    input sw_mode,
    input sw_run_stop,
    input sw_clear,
    output reg en,
    output reg clear,
    output reg mode
);
    
    localparam STOP = 0, RUN = 1, CLEAR = 2;
    reg [1:0] state, state_next;

    always @(posedge clk, posedge reset) begin
        if(reset) begin
            state <= STOP;
        end else begin
            state <= state_next;
        end
    end

    always @(*) begin
        state_next = state;
        en = 1'b0;
        clear = 1'b0;
        mode = sw_mode;
        case(state)
        STOP: begin
            en = 1'b0;
            clear = 1'b0;
            if (sw_run_stop) state_next = RUN;
            else if (sw_clear) state_next = CLEAR;
        end
        
        RUN: begin
            en = 1'b1;
            clear = 1'b0;
            if(sw_run_stop == 1'b0) state_next = STOP;
        end
        
        CLEAR: begin
            en = 1'b0;
            clear = 1'b1;
            if(sw_clear == 1'b0) state_next = STOP;
        end
    endcase
    end

endmodule



module comp_dot (
    input [13:0] count,
    output [3:0] dot_data
);

    assign dot_data = ((count%10) < 5) ? 4'b1101 : 4'b1111; 

endmodule


// module counter_CU (
//     input clk, reset,
//     input sw_run_stop, sw_clear,
//     output reg run_stop, clear
// );
//     parameter STOP = 3'b000, RUN = 3'b001, CLEAR = 3'b010;

//     reg [2:0] state, next;

//     always @(posedge clk, posedge reset) begin
//         if (reset) begin
//             state <= STOP;
//         end else begin 
//             state <= next;
//         end
//     end

//     // next  
//     always @(*) begin
//         next = state;
//         case(state) 

//         STOP: 
//         if(sw_run_stop == 1'b1) next = RUN;
//         else if (sw_clear) next = CLEAR;
//         else next = state;

//         RUN: 
//         if(sw_run_stop == 1'b0) next = STOP;
//         else if (sw_clear) next = CLEAR;
//         else next = state;

//         CLEAR:
//         if(sw_clear == 1'b0) next = STOP;
        
//         default: next = STOP;

//         endcase
//     end

//     // output
//     always @(*) begin
//         case (state)

//         STOP: begin
//         run_stop = 1'b0;
//         clear = 1'b0;
//         end

//         RUN: begin
//         run_stop = 1'b1;
//         clear = 1'b0;
//         end

//         CLEAR: begin
//         run_stop = 1'b0;
//         clear = 1'b1;
//         end

//         default: begin
//         run_stop = 1'b0;
//         clear = 1'b0;
//         end

//     endcase
//     end

// endmodule


module counter (
    input         clk,
    input         reset,
    input         tick,
 //   input         en,
    input         mode,
    input         clear,
    output [13:0] count
);
    reg [$clog2(10000)-1:0] counter;

    assign count = counter;

    always @(posedge clk, posedge reset) begin
        if (reset) begin
            counter <= 0;
        end 
        else begin
            if(clear) begin
                counter <= 0;
            end else begin
//          if(en) begin
                if(mode == 1'b0) begin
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
//end

endmodule


// module counter (
//     input         clk,
//     input         reset,
//     input         tick,
//     input         mode,
//     input run_stop,
//     input clear,
//     output [13:0] count
// );
//     reg [$clog2(10000)-1:0] counter;

//     assign count = counter;

//     always @(posedge clk, posedge reset) begin
//         if (reset) begin
//             counter <= 0;
//         end else if(clear == 1'b1) begin
//             counter <= 0;
//         end else if(run_stop == 1'b0) begin
//             counter <= counter;
//         end else begin
//             if(mode == 1'b0) begin
//             if (tick) begin
//                 if (counter == 9999) begin
//                     counter <= 0;
//                 end else begin
//                     counter <= counter + 1;
//                 end
//             end
//             end else begin
//             if (tick) begin
//                 if (counter == 0) begin
//                     counter <= 9999;
//                 end else begin
//                     counter <= counter - 1;
//                 end
//             end
//         end
//     end
//     end

// endmodule

module clk_div_10hz (
    input  wire clk,
    input  wire reset,
    input en,
    input clear,
    output reg  tick
);
    reg [$clog2(10_000_000)-1:0] div_counter;

    always @(posedge clk, posedge reset) begin
        if (reset) begin
            div_counter <= 0;
            tick <= 1'b0;
        end else begin
            if (en) begin
                if (div_counter == 10_000_000 - 1) begin
                    div_counter <= 0;
                    tick <= 1'b1;
                end else begin
                    div_counter <= div_counter + 1;
                    tick <= 1'b0;
                end
            end
            if(clear) begin
                div_counter <= 0;
                tick <= 1'b0;
            end
        end
    end
endmodule
