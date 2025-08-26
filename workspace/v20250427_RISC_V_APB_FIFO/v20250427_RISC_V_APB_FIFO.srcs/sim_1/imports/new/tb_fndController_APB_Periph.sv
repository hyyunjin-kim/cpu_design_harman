`timescale 1ns / 1ps

class transaction;

    // APB Interface Signals
    rand logic [ 3:0] PADDR;
    rand logic [31:0] PWDATA;
    rand logic        PWRITE;
    rand logic        PENABLE;
    rand logic        PSEL;
    logic      [31:0] PRDATA;  // dut out data
    logic             PREADY;  // dut out data
    // outport signals
    logic      [ 3:0] fndCom;  // dut out data
    logic      [ 7:0] fndFont;  // dut out data

    constraint c_paddr {
        PADDR dist {
            4'h0 := 30,
            4'h4 := 30,
            4'h8 := 30
        };
    }
    constraint c_wdata {
        (PADDR == 0) -> PWDATA inside {1, 0};
        (PADDR == 4) -> PWDATA < 10000;
        (PADDR == 8) -> PWDATA < 4'b1111;
    }

    task display(string name);
        $display(
            "[%s] PADDR=%h, PWDATA=%h, PWRITE=%h, PENABLE=%h, PSEL=%h, PRDATA=%h, PREADY=%h, fndCom=%h, fndFont=%h",
            name, PADDR, PWDATA, PWRITE, PENABLE, PSEL, PRDATA, PREADY, fndCom,
            fndFont);
    endtask  //

endclass  //transaction

interface APB_Slave_Interface;
    logic        PCLK;
    logic        PRESET;
    // APB Interface Signals
    logic [ 3:0] PADDR;
    logic [31:0] PWDATA;
    logic        PWRITE;
    logic        PENABLE;
    logic        PSEL;
    logic [31:0] PRDATA;  // dut out data
    logic        PREADY;  // dut out data
    // outport signals
    logic [ 3:0] fndCom;  // dut out data
    logic [ 7:0] fndFont;  // dut out data

endinterface  //APB_Slave_Interface

class generator;
    mailbox #(transaction) Gen2Drv_mbox;
    event gen_next_event;

    function new(mailbox#(transaction) Gen2Drv_mbox, event gen_next_event);
        this.Gen2Drv_mbox   = Gen2Drv_mbox;
        this.gen_next_event = gen_next_event;
    endfunction  //new()

    task run(int repeat_counter);
        transaction fnd_tr;
        repeat (repeat_counter) begin
            fnd_tr = new();  // make instrance
            if (!fnd_tr.randomize()) $error("Randomization fail!");
            fnd_tr.display("GEN");
            Gen2Drv_mbox.put(fnd_tr);
            @(gen_next_event);  // wait a event from driver
        end
    endtask  //
endclass  //generator

class driver;
    virtual APB_Slave_Interface fnd_intf;
    mailbox #(transaction) Gen2Drv_mbox;
    transaction fnd_tr;

    function new(virtual APB_Slave_Interface fnd_intf,
                 mailbox#(transaction) Gen2Drv_mbox);
        this.fnd_intf = fnd_intf;
        this.Gen2Drv_mbox = Gen2Drv_mbox;
    endfunction  //new()

    task run();
        forever begin
            Gen2Drv_mbox.get(fnd_tr);
            fnd_tr.display("DRV");
            @(posedge fnd_intf.PCLK);
            fnd_intf.PADDR   <= fnd_tr.PADDR;
            fnd_intf.PWDATA  <= fnd_tr.PWDATA;
            fnd_intf.PWRITE  <= 1'b1;
            fnd_intf.PENABLE <= 1'b0;
            fnd_intf.PSEL    <= 1'b1;
            @(posedge fnd_intf.PCLK);
            fnd_intf.PADDR   <= fnd_tr.PADDR;
            fnd_intf.PWDATA  <= fnd_tr.PWDATA;
            fnd_intf.PWRITE  <= 1'b1;
            fnd_intf.PENABLE <= 1'b1;
            fnd_intf.PSEL    <= 1'b1;
            @(posedge fnd_intf.PREADY);
            @(posedge fnd_intf.PCLK);
            @(posedge fnd_intf.PCLK);
        end
    endtask  //

endclass  //driver

class monitor;
    mailbox #(transaction) Mon2Scb_mbox;
    virtual APB_Slave_Interface fnd_intf;
    transaction fnd_tr;

    function new(virtual APB_Slave_Interface fnd_intf,
                 mailbox#(transaction) Mon2Scb_mbox);
        this.fnd_intf = fnd_intf;
        this.Mon2Scb_mbox = Mon2Scb_mbox;
    endfunction  //new()

    task run();
        forever begin
            fnd_tr = new();  // make instrance
            @(posedge fnd_intf.PREADY);
            @(posedge fnd_intf.PCLK);
            fnd_tr.PADDR   = fnd_intf.PADDR;
            fnd_tr.PWDATA  = fnd_intf.PWDATA;
            fnd_tr.PWRITE  = fnd_intf.PWRITE;
            fnd_tr.PENABLE = fnd_intf.PENABLE;
            fnd_tr.PSEL    = fnd_intf.PSEL;
            fnd_tr.PRDATA  = fnd_intf.PRDATA;
            fnd_tr.PREADY  = fnd_intf.PREADY;
            fnd_tr.fndCom  = fnd_intf.fndCom;
            fnd_tr.fndFont = fnd_intf.fndFont;
            fnd_tr.display("MON");
            Mon2Scb_mbox.put(fnd_tr);
            @(posedge fnd_intf.PCLK);
        end
    endtask  //run
endclass  //monitor

class scoreboard;
    mailbox #(transaction) Mon2Scb_mbox; // monitor에서 보낸 tr 를 get()으로 받아와 검증 시작작
    transaction fnd_tr;
    event gen_next_event;

    // 내부 통계 변수들 
    logic [31:0] write_cnt;
    logic [31:0] read_cnt;
    logic [31:0] fnd_pass_cnt;
    logic [31:0] fnd_fail_cnt;
    logic [31:0] total_cnt;

    // reference model
    logic [31:0] refFndReg[0:2];  
    //refFndReg[0]:On/Off 제어 레지스터, [1]:출력할 숫자(0~9999), [2]:자리선택제어
    int refFndFont[16] = '{
        8'hc0,
        8'hf9,
        8'ha4,
        8'hb0,
        8'h99,
        8'h92,
        8'h82,
        8'hf8,
        8'h80,
        8'h90,
        8'h88,
        8'h83,
        8'hc6,
        8'ha1,
        8'h86,
        8'h8e
    };
    // function 
    // new() 생성자는 반드시 function으로 선언해야한다.
    // 지금 아래의 코드는 값 대입 또는 초기화만 하고 있다.
    function new(mailbox#(transaction) Mon2Scb_mbox, event gen_next_event);
        this.gen_next_event = gen_next_event;
        this.Mon2Scb_mbox   = Mon2Scb_mbox;
        foreach (refFndReg[i]) begin
            refFndReg[i] = 0;
        end

        write_cnt = 0;
        read_cnt = 0;
        fnd_pass_cnt = 0;
        fnd_fail_cnt = 0;
        total_cnt = 0;
    endfunction  //new()

    // function에서는 $display()를 사용할 수 없다. (시뮬레이션 시간 관련 함수 사용 금지)
    // 전역 변수의 값 변경은 상태 변화를 유발하는 행동이므로 task에서 수행해야 적합하다. fnd_fail_cnt++
    task fnd_check();
        case (fnd_tr.fndCom)
            4'b1110: begin
                     // act_low여서 ~ 붙는다       // 참조 모델의 예측값 == DUT의 실제 출력
                if ({~refFndReg[2][0],refFndFont[refFndReg[1]%10][6:0]} == fnd_tr.fndFont) begin
                    $display("Match fndFont: %h == %h", {
                             ~refFndReg[2][0], refFndFont[refFndReg[1]%10][6:0] // 1bit + 7bit = FND_8bit
                             }, fnd_tr.fndFont);
                    fnd_pass_cnt++;
                end else begin
                    $display("Mismatch fndFont: %h != %h", {
                             ~refFndReg[2][0], refFndFont[refFndReg[1]%10][6:0]
                             }, fnd_tr.fndFont);
                    fnd_fail_cnt++;
                end
            end
            4'b1101: begin
                if ({~refFndReg[2][1],refFndFont[refFndReg[1]/10 %10][6:0]} == fnd_tr.fndFont) begin
                    $display("Match fndFont: %h == %h", {
                             ~refFndReg[2][1],
                             refFndFont[refFndReg[1]/10%10][6:0]},
                             fnd_tr.fndFont);
                    fnd_pass_cnt++;
                end else begin
                    $display("Mismatch fndFont: %h != %h", {
                             ~refFndReg[2][1],
                             refFndFont[refFndReg[1]/10%10][6:0]},
                             fnd_tr.fndFont);
                    fnd_fail_cnt++;
                end
            end
            4'b1011: begin
                if ({~refFndReg[2][2],refFndFont[refFndReg[1]/100 %10][6:0]} == fnd_tr.fndFont) begin
                    $display("Match fndFont: %h == %h", {
                             ~refFndReg[2][2],
                             refFndFont[refFndReg[1]/100%10][6:0]},
                             fnd_tr.fndFont);
                    fnd_pass_cnt++;
                end else begin
                    $display("Mismatch fndFont: %h != %h", {
                             ~refFndReg[2][2],
                             refFndFont[refFndReg[1]/100%10][6:0]},
                             fnd_tr.fndFont);
                    fnd_fail_cnt++;
                end
            end
            4'b0111: begin
                if ({~refFndReg[2][3],refFndFont[refFndReg[1]/1000 %10][6:0]} == fnd_tr.fndFont) begin
                    $display("Match fndFont: %h == %h", {
                             ~refFndReg[2][3],
                             refFndFont[refFndReg[1]/1000%10][6:0]},
                             fnd_tr.fndFont);
                    fnd_pass_cnt++;
                end else begin
                    $display("Mismatch fndFont: %h != %h", {
                             ~refFndReg[2][3],
                             refFndFont[refFndReg[1]/1000%10][6:0]},
                             fnd_tr.fndFont);
                    fnd_fail_cnt++;
                end
            end
        endcase
    endtask  //fnd_check
    // transaction 결과를 받아서 검증하고, 통계를 집계하며, 테스트 종료 조건을 관리하는 역할할
    task run(int repeat_counter);  // repeat_counter는 총 트랜잭션 수행 횟수수
        forever begin
            Mon2Scb_mbox.get(fnd_tr);  // monitor로부터 transaction을 받아옴.
            fnd_tr.display("SCB");     // 받은 트랜잭션 내용을 출력
            total_cnt++;               // 전체 트랜잭션 수 증가가
            if (fnd_tr.PWRITE) begin   // 쓰기 트랜잭션인지 확인
                refFndReg[fnd_tr.PADDR[3:2]] = fnd_tr.PWDATA; // 주소에 따라 refFndReg을 업데이트
                write_cnt++;
                if (refFndReg[0][0] == 0) begin  // 출력 off 상태인지 확인
                    if (4'b0000 != ~fnd_tr.fndCom) begin //전체 off라면 ~fndCom == 4'b0000
                        $display("Mismatch fndCom_OFFMODE: %h != %h", 4'b0000,
                                 ~fnd_tr.fndCom);
                        fnd_fail_cnt++;  // 출력 off 상태에서 fndCom이 4'b1111이 아니였다면 fail
                    end else begin
                        $display("Match fndCom_OFFMODE: %h == %h", 4'b0000,
                                 ~fnd_tr.fndCom);
                        fnd_pass_cnt++;
                    end
                end else begin // 출력이 on 상태일때때
                    fnd_check(); // 개별 자리와 숫자 출력이 올바른지 검사하는 fnd_check() 실행행
                end
            end else begin  // pwrite != 1이라면
                read_cnt++; // read 카운트 증가가
            end
            if (total_cnt == repeat_counter) begin
                $display("===========================================");
                $display("============ FND Scoreboard =============");
                $display("===========================================");
                $display("Total: %0d, Write: %0d, Read: %0d", total_cnt,
                         write_cnt, read_cnt);
                $display("FND Pass: %0d, Fail: %0d", fnd_pass_cnt,
                         fnd_fail_cnt);
                $display("===========================================");
                $display("======= testbench is finished =======");
                $display("===========================================");
            end
            ->gen_next_event;  // generator에 다음 트랜잭션을 만들어도 된다는 신호 만들기
        end                    // 시스템베릴로그에서 -> 는 이벤트를 발생시키는 트리거 연산자이다.
                               // generator쪽에서 기다리고 있는 이벤트를 지금 발생시키는 명령어어
    endtask  //run()
endclass  //scoreboard;


class environment;
    mailbox #(transaction) Gen2Drv_mbox;
    mailbox #(transaction) Mon2Scb_mbox;
   // virtual APB_Slave_Interface fnd_intf;
    generator fnd_gen;
    driver fnd_drv;
    monitor fnd_mon;
    scoreboard fnd_scb;
    event gen_next_event;

    function new(virtual APB_Slave_Interface fnd_intf);
        Gen2Drv_mbox = new();
        Mon2Scb_mbox = new();
        this.fnd_gen = new(Gen2Drv_mbox, gen_next_event);
        this.fnd_drv = new(fnd_intf, Gen2Drv_mbox);
        this.fnd_mon = new(fnd_intf, Mon2Scb_mbox);
        this.fnd_scb = new(Mon2Scb_mbox, gen_next_event);
    endfunction  //new()

    task run(int count);
        fork
            fnd_gen.run(count);
            fnd_drv.run();
            fnd_mon.run();
            fnd_scb.run(count);
            // @(posedge fnd_intf.PCLK);
            // @(posedge fnd_intf.PCLK);
            // @(posedge fnd_intf.PCLK);

        join_any
        ;
    endtask  //
endclass  //environment

module tb_fndController_APB_Periph_ ();

    environment fnd_env;
    APB_Slave_Interface fnd_intf ();

    always #5 fnd_intf.PCLK = ~fnd_intf.PCLK;

    FndController_Periph dut (
        // global signal
        .PCLK(fnd_intf.PCLK),
        .PRESET(fnd_intf.PRESET),
        // APB Interface Signals
        .PADDR(fnd_intf.PADDR),
        .PWDATA(fnd_intf.PWDATA),
        .PWRITE(fnd_intf.PWRITE),
        .PENABLE(fnd_intf.PENABLE),
        .PSEL(fnd_intf.PSEL),
        .PRDATA(fnd_intf.PRDATA),
        .PREADY(fnd_intf.PREADY),
        // outport signals
        .fndCom(fnd_intf.fndCom),
        .fndFont(fnd_intf.fndFont)
    );

    initial begin
        fnd_intf.PCLK   = 0;
        fnd_intf.PRESET = 1;
        #10 fnd_intf.PRESET = 0;
        fnd_env = new(fnd_intf);
        fnd_env.run(1000);
        #100000;
        $finish;
    end
endmodule
