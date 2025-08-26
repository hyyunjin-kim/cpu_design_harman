`timescale 1ns / 1ps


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
