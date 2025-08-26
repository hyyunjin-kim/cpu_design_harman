`timescale 1ns / 1ps

interface ram_intf (  // interface 정의
    input bit clk  // logic : 0 1 x z  , bit : 0 1 뿐
);
    logic [4:0] addr;
    logic [7:0] wData;
    logic [7:0] rData;
    logic we;

    clocking cb @ (posedge clk);      // 테스트벤치용 clocking block : clk 기준으로 동기화
        default input #1 output #1;   // 입력/출력 모두 #1 지연 사용
        output addr, wData, we;       // testbench 기준으로 output
        input rData;
    endclocking

endinterface  //ram_intf

class transaction;
    rand logic [4:0] addr;    // 랜덤 주소
    rand logic [7:0] wData;   // 랜덤 쓰기 데이터
    rand logic       we;      // 랜덤 write enable 신호
    logic      [7:0] rData;   // 읽은 데이터 저장 변수 (random 아님)

    task display(string name);  // transaction 내용 출력용 함수
        $display("[%S] addr =%h, wData=%h, we=%d, rData=%h", name, addr, wData,
                 we, rData);
    endtask  //display
endclass  //transaction

class generator;  // 내부에서 transaction 생성, mailbox 정보 알아야하고
    mailbox #(transaction) GenToDrv_mbox;  // 생성한 transaction을 driver로 전달한 mailbox
                                           // GenToDrv_mbox 이게 멤버변수
    function new(mailbox#(transaction) GenToDrv_mbox); // 생성자 // 멤버함수
        this.GenToDrv_mbox = GenToDrv_mbox;  // this는 현재 클래스 자기 자신을 가리키는 키워드
                                             // 이름이 같아서 헷갈리니까 사용
                                             // this.GenToDrv_mbox는 클래스 안의 멤버변수,
                                             // GenToDrv_mbox는 함수의 매개변수
    endfunction  //new()

    task run(int repeat_counter);
        transaction ram_tr;
        repeat (repeat_counter) begin   // transaction을 반복 생성
            ram_tr = new();
            if (!ram_tr.randomize()) $error("Randomization failed!!!");
            ram_tr.display("GEN");     // 생성한 transaction 출력력
            GenToDrv_mbox.put(ram_tr); // put : 데이터를 mailbox에 넣음
        end
    endtask  //run
endclass  //generator

class driver;
    mailbox #(transaction) GenToDrv_mbox;  // generator로부터 받을 mailbox
    virtual ram_intf ram_if;               // 인터페이스 핸들 (가상 인터페이스)
    function new(mailbox#(transaction) GenToDrv_mbox, virtual ram_intf ram_if);
        this.GenToDrv_mbox = GenToDrv_mbox;
        this.ram_if = ram_if;
    endfunction  //new()

    task run();           // 트랜잭션을 받아서 DUT에 신호 넣는 루프
        transaction ram_tr;
        forever begin         // sw을 hw에 넣으려면 non-blocking으로 넣어주어야한다.
            GenToDrv_mbox.get(ram_tr);        // 트랜잭션 하나 받음
            ram_if.cb.addr  <= ram_tr.addr;   //왼쪽은 HW, 오른쪽은 SW  // 주소 설정
            ram_if.cb.wData <= ram_tr.wData;  // 쓰기 데이터 설정
            ram_if.cb.we    <= ram_tr.we;     // 쓰기 여부 설정
            ram_tr.display("DRV");  // 보냈다라는 표시 // 출력 확인
            //@(posedge ram_if.cb.clk);  // 1clk이 기다려야 값이 들어간다.
            @(ram_if.cb)            // 클럭 동기화
            ram_if.cb.we <= 1'b0;   // 쓰기 완료 후 비활성화
        end
    endtask  //automatic
endclass  //driver

class monitor;
    mailbox #(transaction) MonToSCB_mbox;  // scoreboard로 보낼 mailbox
    virtual ram_intf ram_if;               // virtual은 클래스 내부에서 이 인터페이스를
                                           // 다룰 수 있게 해주는 키워드
    function new(mailbox#(transaction) MonToSCB_mbox, virtual ram_intf ram_if);
        this.MonToSCB_mbox = MonToSCB_mbox;
        this.ram_if = ram_if;
    endfunction  //new()

    task run(); 
        transaction ram_tr;
        forever begin
            //@(posedge ram_if.cb.clk);
            @(ram_if.cb)                   // 클럭 동기화
            ram_tr       = new();          // 트랜잭션 생성
            ram_tr.addr  = ram_if.addr;    // 주소 복사
            ram_tr.wData = ram_if.wData;   // 쓰기 데이터 복사
            ram_tr.we    = ram_if.we;      // 쓰기 여부 복사
            ram_tr.rData = ram_if.rData;   // 읽은 데이터 복사
            ram_tr.display("MON");         // 확인 출력
            MonToSCB_mbox.put(ram_tr);     // scoreboard로 전달
        end
    endtask  //
endclass  //monitor

class scoreboard;
    mailbox #(transaction) MonToSCB_mbox;

    logic [7:0] ref_model[0:2**5-1];

    function new(mailbox #(transaction) MonToSCB_mbox);
        this.MonToSCB_mbox = MonToSCB_mbox;
        foreach (ref_model[i]) ref_model[i] = 0; // foreach 뭔지 검색해보기
        // for문과 비슷한데 i값을 스스로 센다. i가 스스로 증가
     endfunction //new()

     task run();
        transaction ram_tr;
        forever begin
            MonToSCB_mbox.get(ram_tr);
            if(ram_tr.we) begin
                ref_model[ram_tr.addr] = ram_tr.wData;
            end
            else begin
                if (ref_model[ram_tr.addr] == ram_tr.rData) begin
                    $display("PASS!! Matched Data! ref_model : %h == rData: %h", ref_model[ram_tr.addr], ram_tr.rData);
                end
                else begin
                    $display("FAIL!! Dismatched Data! ref_model: %h == rData: %h", ref_model[ram_tr.addr], ram_tr.rData);
                end
            end
        end
     endtask //
endclass //scoreboard

class environment;
    mailbox #(transaction) GenToDrV_mbox;
    mailbox #(transaction) MonToSCB_mbox;
    generator ram_gen;
    driver ram_drv;
    monitor ram_mon;
    scoreboard ram_scb;

    function new(virtual ram_intf ram_if);
        GenToDrV_mbox = new();
        MonToSCB_mbox = new();
        ram_gen = new(GenToDrV_mbox);
        ram_drv = new(GenToDrV_mbox, ram_if);
        ram_mon = new(MonToSCB_mbox, ram_if);
        ram_scb = new(MonToSCB_mbox);
    endfunction //new()

    task run(int count);
        fork
            ram_gen.run(count);
            ram_drv.run();
            ram_mon.run();
            ram_scb.run();
        join_any
    endtask 
endclass //envirment

module tb_ram ();
    bit clk;

    environment env;
    ram_intf ram_if (clk);

    ram dut (.intf(ram_if));

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        env = new(ram_if);
        env.run(10);
        #50;
        $finish;
    end
endmodule