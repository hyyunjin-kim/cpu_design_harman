`timescale 1ns / 1ps

module rom (
    input  logic [31:0] addr,
    output logic [31:0] data
);
    logic [31:0] rom[0:15];

    initial begin
        //rom[x]=32'b fucn7 _ rs2 _ rs1 _f3 _ rd  _opcode; // R-Type
        rom[0] = 32'b0000000_00001_00000_000_00100_0110011; // add x4, x2, x1
        rom[1] = 32'b0100000_00001_00010_000_00101_0110011; // sub x5, x2, x1
        //rom[x]=32'b imm7 _ rs2 _ rs1 _f3 _ imm5  _opcode; // S-Type
        rom[2] = 32'b0000000_00010_00000_010_01000_0100011; // sw x2, 8(x0) // sw rs2, imm(rs1)
        //rom[x]=32'b imm12 _ rs1 _ f3 _rd _ opcode; // L-Type
        rom[3] = 32'b000000000000_00001_010_00111_0000011;  // lw x7, 0(x1) // lw rd, imm(rs1)
        //rom[x]=32'b imm7(12) _ shamt5 _ rs1 _ f3 _ rd _ opcode; // I-Type
        rom[4] = 32'b0000000_01001_00001_000_00110_0010011; // addi x6, 9(x1)
        rom[5] = 32'b0000000_01001_00001_010_00111_0010011; // SLTi x7, 9(x1)
        rom[6] = 32'b0000000_01001_00001_011_01000_0010011; // SLTIU x8, 9(x1)
        rom[7] = 32'b0000000_01001_00001_100_01001_0010011; // xori x9, 9(x1)
        rom[8] = 32'b0000000_01001_00001_110_01010_0010011; // ori x10, 9(x1)
        rom[9] = 32'b0000000_01001_00001_111_01011_0010011; // andi x11, 9(x1)
        rom[10] = 32'b0000000_01001_00001_001_01100_0010011; // SLLi x12, 9(x1) //shamt 필요
        rom[11] = 32'b0000000_01001_00001_101_01101_0010011; // SRLi x13, 9(x1) //shamt 필요
        rom[12] = 32'b0100000_01001_00001_101_01110_0010011; // SRAi x14, 9(x1) //shamt 필요
        
        //rom[x]=32'b imm7 _ rs2 _ rs1 _f3 _ imm5  _opcode; // S-Type
        rom[13] = 32'b0000000_00011_00001_000_01011_0100011;  // sb x3, 
    end
    assign data = rom[addr[31:2]];
endmodule
