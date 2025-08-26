`timescale 1ns / 1ps



module ram(
    ram_intf intf //intf = interface    // ram_intf라는 interface 타입의 포트 선언 (이름은 intf)
);
    logic [7:0] mem[0:2**5-1]; 

    initial begin
        foreach (mem[i]) mem[i] = 0;   // foreach는 for랑 비슷! 대신 i값이 자동 증가가
    end

    always_ff @( posedge intf.clk ) begin : blockName
        if (intf.we) mem[intf.addr] <= intf.wData;
    end

    assign intf.rData = mem[intf.addr];
endmodule
