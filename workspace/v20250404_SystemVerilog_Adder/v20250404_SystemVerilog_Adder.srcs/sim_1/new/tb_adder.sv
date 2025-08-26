`timescale 1ns / 1ps

interface adder_intf;
    logic [7:0] a;
    logic [7:0] b;
    logic [7:0] sum;
    logic carry;
endinterface //adder_intf

class transaction;  // 객체 간 상호 작용
    rand bit [7:0] a;  // bit는 two state이다. 0하고 1만 들어간다.
    rand bit [7:0] b;  // rand : 나는 random값 8bit를 만들거야
endclass //transaction

class generator;     // class 이름
    transaction tr;  // 변수
    mailbox #(transaction) gen2drv_mbox;  // class 이름 : mailbox //transaction : data type

    function new(mailbox#(transaction) gen2drv_mbox);
        this.gen2drv_mbox = gen2drv_mbox;
    endfunction //new()

    task run(int run_count);   // run : repeat 하겠다
        repeat (run_count) begin
            tr = new();
            tr.randomize();
            gen2drv_mbox.put(tr);
            #10;
        end
    endtask //
endclass //className

class driver;
    transaction tr;
    virtual adder_intf adder_if;  // interface 이름 , interface 변수이름
    mailbox #(transaction) gen2drv_mbox;
    function new(mailbox#(transaction) gen2drv_mbox, virtual adder_intf adder_if);
        this.gen2drv_mbox = gen2drv_mbox;
        this.adder_if = adder_if;
    endfunction //new()

    task reset();
        adder_if.a = 0;
        adder_if.b = 0;
    endtask

    task run();
        forever 
             begin
                gen2drv_mbox.get(tr);
                adder_if.a = tr.a;
                adder_if.b = tr.b;
                #10;
             end
    endtask
endclass //driver

class environment;
    generator gen;
    driver drv;
    mailbox #(transaction) gen2drv_mbox;

    function new(virtual adder_intf adder_if);
        gen2drv_mbox = new();
        gen = new(gen2drv_mbox);
        drv = new(gen2drv_mbox, adder_if);
    endfunction

    task  run();
        fork
            gen.run(10000);
            drv.run();
        join_any
        #10 $finish;
    endtask //
endclass

module tb_adder();
    environment env;
    adder_intf adder_if();

    adder dut(
    .a(adder_if.a),
    .b(adder_if.b),
    .sum(adder_if.sum),
    .carry(adder_if.carry)
    );

    initial begin
        env = new(adder_if);
        env.run();
    end
endmodule