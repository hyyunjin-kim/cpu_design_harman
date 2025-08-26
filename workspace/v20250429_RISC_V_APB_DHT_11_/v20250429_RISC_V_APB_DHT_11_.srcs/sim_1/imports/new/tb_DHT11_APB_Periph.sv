`timescale 1ns / 1ps

class transaction;

    // APB Interface Signals
    rand logic [ 4:0] PADDR;
    rand logic [31:0] PWDATA;
    rand logic        PWRITE;
    logic             PENABLE;
    logic             PSEL;
    logic      [31:0] PRDATA;
    logic             PREADY;

    // random data
    rand logic [7:0] humidity_int;
    rand logic [7:0] humidity_dec;
    rand logic [7:0] temperature_int;
    rand logic [7:0] temperature_dec;
    logic [7:0] checksum;
    logic [39:0] sensor_data;

    constraint sensor_data_format{
        humidity_int inside {[0:99]};
        humidity_dec inside {[0:99]};
        temperature_int inside {[0:99]};
        temperature_dec inside {[0:99]};
    }

    constraint pwrite{
        PWRITE dist {0 := 90, 1 := 10};
    }

    constraint paddr{
        if(PWRITE == 1) PADDR inside {5'h0};
        else           PADDR inside {5'h4, 5'h8, 5'hc, 5'h10, 5'h14};
    }

    constraint pwdata{
        PWDATA inside {1};
    }

    function void post_randomize();
        checksum = humidity_int + humidity_dec + temperature_int + temperature_dec;
        sensor_data = {humidity_int, humidity_dec, temperature_int, temperature_dec, checksum};
    endfunction

    task display(string name);
        $display(
            "[%s] PADDR=%h, PWDATA=%h, PWRITE=%h, PENABLE=%h, PSEL=%h, PRDATA=%h, PREADY=%h, humidity_int=%d, humidity_dec=%d, temperature_int=%d, temperature_dec=%d, checksum=%d",
            name, PADDR, PWDATA, PWRITE, PENABLE, PSEL, PRDATA, PREADY, humidity_int, humidity_dec, temperature_int, temperature_dec, checksum);
    endtask 
endclass  //transaction


interface APB_Slave_Interface;
    logic        PCLK;
    logic        PRESET;
    // APB Interface Signals
    logic [ 4:0] PADDR;
    logic [31:0] PWDATA;
    logic        PWRITE;
    logic        PENABLE;
    logic        PSEL;
    logic [31:0] PRDATA;  // dut out data
    logic        PREADY;  // dut out data
    tri          dht_io;
    logic        dht_data;
    logic        io_oe;

    assign dht_io = io_oe ? dht_data : 1'bz;

endinterface  //APB_Slave_Interface

class generator;
    mailbox #(transaction) Gen2Drv_mbox;
    event gen_next_event;

    function new(mailbox#(transaction) Gen2Drv_mbox, event gen_next_event);
        this.Gen2Drv_mbox   = Gen2Drv_mbox;
        this.gen_next_event = gen_next_event;
    endfunction  //new()

    task run(int repeat_counter);
        transaction dht_tr;
        repeat (repeat_counter) begin
            dht_tr = new();  // make instance
            if (!dht_tr.randomize()) $error("Randomization fail!");
            dht_tr.display("GEN");
            Gen2Drv_mbox.put(dht_tr);
            @(gen_next_event);  // wait a event from scoreboard
        end
    endtask
endclass  //generator


class driver;
    virtual APB_Slave_Interface dht_intf;
    mailbox #(transaction) Gen2Drv_mbox;
    mailbox #(transaction) Drv2Mon_mbox;
    transaction dht_tr;

    bit bit_value;

    function new(virtual APB_Slave_Interface dht_intf,
                 mailbox#(transaction) Gen2Drv_mbox,
                 mailbox #(transaction) Drv2Mon_mbox);
        this.dht_intf = dht_intf;
        this.Gen2Drv_mbox = Gen2Drv_mbox;
        this.Drv2Mon_mbox = Drv2Mon_mbox;
    endfunction  //new()

    task run();
        forever begin
            Gen2Drv_mbox.get(dht_tr);
            dht_tr.display("DRV");
            // SETUP state
            @(posedge dht_intf.PCLK);
            dht_intf.PADDR   <= dht_tr.PADDR;  // 주소 설정
            dht_intf.PWDATA  <= dht_tr.PWDATA; // 쓰기 데이터 설정
            dht_intf.PWRITE  <= dht_tr.PWRITE;  //
            dht_intf.PENABLE <= 1'b0;
            dht_intf.PSEL    <= 1'b1;
            @(posedge dht_intf.PCLK);
            // Access state
            dht_intf.PENABLE <= 1'b1;
            @(posedge dht_intf.PREADY);
            @(posedge dht_intf.PCLK);
            // @(posedge dht_intf.PCLK);
            // @(posedge dht_intf.PCLK);
            // @(posedge dht_intf.PCLK);
            // @(posedge dht_intf.PCLK);

            if(dht_tr.PWRITE && dht_tr.PWDATA && (dht_tr.PADDR[4:2] == 0)) begin
                dht_tr.display("DRV_TRIGGER");
                #18000000; 
                  #30000;
                  
                  // 여기서부턴 SYNC_LOW 여서 내가 센서 응답을 직접 넣어줌
                  dht_intf.io_oe <= 1'b1;
                  sensor_response();   // 밑의 task 실행행
                  
                  Drv2Mon_mbox.put(dht_tr);  // scoreboard로 보낼 tr

                  wait(dht_intf.PREADY == 1);
                  dht_intf.io_oe <= 1'b0;
                  @(posedge dht_intf.PCLK);
                  dht_intf.PENABLE <= 1'b0;
            
            end else begin
                // trigger가 안되는 상황 -> 그냥 PREADY 기다린다.
                dht_tr.display("DHT NOT TRIGGER");
                Drv2Mon_mbox.put(dht_tr);
                wait(dht_intf.PREADY == 1);
                @(posedge dht_intf.PCLK);
                dht_intf.PENABLE <= 1'b0;
            end
        end
    endtask  //
    
    task sensor_response();
        // SYNC_LOW
        dht_intf.dht_data <= 0;
        #80000;
        // SYNC_HIGH
        dht_intf.dht_data <= 1;
        #80000;
        // sensor 40bit 값 받기
        dht11_send_bits(40);          // 나는 32번으로 충분하다 생각각
    endtask

    task dht11_send_bits(int bit_count);
        for(int i = 0; i< bit_count; i++) begin
            // DATA_SYNC
            dht_intf.dht_data <= 0;
            #40000;
            // dht11 0,1 신호는 1의 유지 시간으로 판별
            dht_intf.dht_data <= 1;
            
            bit_value = dht_tr.sensor_data[39-i]; // MSB first
            if(bit_value == 0)
                 #(30000);   // 30us -> 0
            else 
                #(70000);    // 70us -> 1
            dht_intf.dht_data <= 0;   // 40bit 받고 센서 연결 끊기 전 50us동안 0을 띈다.
        end
    endtask // 
endclass  //driver

class monitor;
    mailbox #(transaction) Mon2Scb_mbox;
    mailbox #(transaction) Drv2Mon_mbox;
    virtual APB_Slave_Interface dht_intf;
    transaction drv_tr; // reference
    transaction dht_tr;

    function new(virtual APB_Slave_Interface dht_intf,
                 mailbox #(transaction) Mon2Scb_mbox,
                 mailbox #(transaction) Drv2Mon_mbox);
        this.dht_intf = dht_intf;
        this.Mon2Scb_mbox = Mon2Scb_mbox;
        this.Drv2Mon_mbox = Drv2Mon_mbox;
    endfunction  //new()

    task run();
        forever begin
            dht_tr = new();
            @(posedge dht_intf.PREADY);  // DUT가 데이터를 준비했다는 신호(PREADY) 감지
            @(posedge dht_intf.PCLK);    // 클럭이 올라갈 때 신호를 읽다. 타이밍 맞추기 위함

            Drv2Mon_mbox.get(drv_tr);
            // random 값 만드는거 가져오는 중
            dht_tr         = new();
            dht_tr.sensor_data      = drv_tr.sensor_data;
            dht_tr.humidity_int     = drv_tr.humidity_int;
            dht_tr.humidity_dec     = drv_tr.humidity_dec;
            dht_tr.temperature_int  = drv_tr.temperature_int;
            dht_tr.temperature_dec  = drv_tr.temperature_dec;
            dht_tr.checksum         = drv_tr.checksum;
            // DUT로부터 가져오는 값
            dht_tr.PADDR   = dht_intf.PADDR;  // DUT 인터페이스 신호들을 트랜잭션 객체에 저장 
            dht_tr.PWDATA = dht_intf.PWDATA;
            dht_tr.PWRITE = dht_intf.PWRITE;
            dht_tr.PENABLE = dht_intf.PENABLE;
            dht_tr.PSEL = dht_intf.PSEL;
            dht_tr.PRDATA = dht_intf.PRDATA;
            dht_tr.PREADY = dht_intf.PREADY;

            dht_tr.display("MON");  // [MON]이라는 태그와 함께 값들이 찍혀 나온다
            Mon2Scb_mbox.put(dht_tr);  // put으로 완성된 트랜잭션을 scoreboard로 보낸다.
            @(posedge dht_intf.PCLK);
        end
    endtask
endclass  //monitor

class scoreboard;
    mailbox #(transaction) Mon2Scb_mbox;
    transaction dht_tr;
    event gen_next_event;

    logic [31:0] read_cnt;
    logic [31:0] write_cnt;
    logic [31:0] null_cnt;
    logic [31:0] pass_cnt;
    logic [31:0] fail_cnt;
    logic [31:0] total_cnt;

    logic [31:0] refReg[0:4];  // 레퍼런스 레지스터 모델

    function new(mailbox #(transaction) Mon2Scb_mbox, event gen_next_event);
        this.Mon2Scb_mbox = Mon2Scb_mbox;
        this.gen_next_event = gen_next_event;

        foreach (refReg[i]) begin
            refReg[i] = 0;
        end

        read_cnt = 0;
        write_cnt = 0;
        pass_cnt = 0;
        fail_cnt = 0;
        null_cnt = 0;
        total_cnt = 0;        
    endfunction

    task run();
        forever begin
            // monitor로부터 transaction 수신
            Mon2Scb_mbox.get(dht_tr);
            dht_tr.display("SCB");
            total_cnt++;
            if(dht_tr.PWRITE && dht_tr.PWDATA && (dht_tr.PADDR[4:2] == 0)) begin
                // reference register 갱신
                write_cnt++;
                refReg[1] = dht_tr.sensor_data[39:32]; // humidity_int dhir
                refReg[2] = dht_tr.sensor_data[31:24]; // humidity_dec dhdr
                refReg[3] = dht_tr.sensor_data[23:16]; // temperature_int dtir
                refReg[4] = dht_tr.sensor_data[15:8];  // temperature_dec dtdr
                refReg[5] = dht_tr.sensor_data[7: 0];  // check sum dcr
                $display ("WRITE COMPLETE");
            end
            else if (!dht_tr.PWRITE) begin
                read_cnt++;
                if(dht_tr.PADDR[4:2] == 1)begin
                    if (refReg[(dht_tr.PADDR[4:2])][7:0] == dht_tr.PRDATA[7:0]) begin
                        $display("DHI PASS!, %d, %d", refReg[(dht_tr.PADDR[4:2])][7:0], dht_tr.PRDATA[7:0]);
                        pass_cnt = pass_cnt+1;
                    end else begin
                        $display("DHI FAIL!, %d, %d", refReg[(dht_tr.PADDR[4:2])][7:0], dht_tr.PRDATA[7:0]);
                        fail_cnt = fail_cnt+1;
                    end
                end
                if(dht_tr.PADDR[4:2] == 2)begin
                    if (refReg[(dht_tr.PADDR[4:2])][7:0] == dht_tr.PRDATA[7:0]) begin
                        $display("DHD PASS!, %d, %d", refReg[(dht_tr.PADDR[4:2])][7:0], dht_tr.PRDATA[7:0]);
                        pass_cnt++;
                    end else begin
                        $display("DHD FAIL!, %d, %d", refReg[(dht_tr.PADDR[4:2])][7:0], dht_tr.PRDATA[7:0]);
                        fail_cnt++;
                    end
                end
                if(dht_tr.PADDR[4:2] == 3)begin
                    if (refReg[(dht_tr.PADDR[4:2])][7:0] == dht_tr.PRDATA[7:0]) begin
                        $display("DTI PASS!, %d, %d", refReg[(dht_tr.PADDR[4:2])][7:0], dht_tr.PRDATA[7:0]);
                        pass_cnt++;
                    end else begin
                        $display("DTI FAIL!, %d, %d", refReg[(dht_tr.PADDR[4:2])][7:0], dht_tr.PRDATA[7:0]);
                        fail_cnt++;
                    end
                end
                if(dht_tr.PADDR[4:2] == 4)begin
                    if (refReg[(dht_tr.PADDR[4:2])][7:0] == dht_tr.PRDATA[7:0]) begin
                        $display("DTD PASS!, %d, %d", refReg[(dht_tr.PADDR[4:2])][7:0], dht_tr.PRDATA[7:0]);
                        pass_cnt++;
                    end else begin
                        $display("DTD FAIL!, %d, %d", refReg[(dht_tr.PADDR[4:2])][7:0], dht_tr.PRDATA[7:0]);
                        fail_cnt++;
                    end
                end
                if(dht_tr.PADDR[4:2] == 5)begin
                    if (refReg[(dht_tr.PADDR[4:2])][7:0] == dht_tr.PRDATA[7:0]) begin
                        $display("CHECKSUM PASS!, %d, %d", refReg[(dht_tr.PADDR[4:2])][7:0], dht_tr.PRDATA[7:0]);
                        pass_cnt++;
                    end else begin
                        $display("CHECKSUM FAIL!, %d, %d", refReg[(dht_tr.PADDR[4:2])][7:0], dht_tr.PRDATA[7:0]);
                        fail_cnt++;
                    end
                end
            end else begin
                $display("NULL Occured");
                null_cnt++;
            end
            ->gen_next_event;
        end
    endtask
endclass //scoreboard

class environment;
    mailbox #(transaction) Gen2Drv_mbox;
    mailbox #(transaction) Drv2Mon_mbox;
    mailbox #(transaction) Mon2Scb_mbox;

    generator dht_gen;
    driver dht_drv;
    monitor dht_mon;
    scoreboard dht_scb;
    event gen_next_event;

    function new(virtual APB_Slave_Interface dht_intf);
        this.Gen2Drv_mbox = new();
        this.Drv2Mon_mbox = new();
        this.Mon2Scb_mbox = new();
        this.dht_gen = new(Gen2Drv_mbox, gen_next_event);
        this.dht_drv = new(dht_intf, Gen2Drv_mbox, Drv2Mon_mbox);
        this.dht_mon = new(dht_intf, Mon2Scb_mbox, Drv2Mon_mbox);
        this.dht_scb = new(Mon2Scb_mbox, gen_next_event);
    endfunction  //new()

    task run(int count);
        fork
            dht_gen.run(count);
            dht_drv.run();
            dht_mon.run();
            dht_scb.run();
        join_any
    endtask  //
endclass  //environment

module tb_DHT11_APB_Periph ();
    environment dht_env;
    APB_Slave_Interface dht_intf ();

    always #5 dht_intf.PCLK = ~dht_intf.PCLK;

    DHT11_periph dut (
        // global signal
        .PCLK(dht_intf.PCLK),
        .PRESET(dht_intf.PRESET),
        // APB Interface Signals
        .PADDR(dht_intf.PADDR),
        .PWDATA(dht_intf.PWDATA),
        .PWRITE(dht_intf.PWRITE),
        .PENABLE(dht_intf.PENABLE),
        .PSEL(dht_intf.PSEL),
        .PRDATA(dht_intf.PRDATA),
        .PREADY(dht_intf.PREADY),
        .dht_io(dht_intf.dht_io)
    );

        initial begin
            dht_intf.PCLK = 0;
            dht_intf.PRESET = 1;
            #10 dht_intf.PRESET = 0;
            dht_env = new(dht_intf);
            dht_env.run(50);
            #1000;
            $display("=================");
            $display("Total  Count : %0d", dht_env.dht_scb.total_cnt);
            $display("Read  Count : %0d", dht_env.dht_scb.read_cnt);
            $display("Write Count : %0d", dht_env.dht_scb.write_cnt);
            $display("Null Count : %0d", dht_env.dht_scb.null_cnt);
            $display("Pass  Test  : %0d", dht_env.dht_scb.pass_cnt);
            $display("Fail  Test  : %0d", dht_env.dht_scb.fail_cnt);
            $display("=================");
            $finish;
        end
endmodule
