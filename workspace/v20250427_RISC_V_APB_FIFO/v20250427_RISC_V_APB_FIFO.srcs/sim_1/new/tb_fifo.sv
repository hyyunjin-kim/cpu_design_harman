`timescale 1ns / 1ps


module tb_fifo();
    logic        PCLK;
    logic        PRESET;
    logic [ 3:0] PADDR;
    logic [31:0] PWDATA;
    logic        PWRITE;
    logic        PENABLE;
    logic        PSEL;
    logic [31:0] PRDATA;
    logic        PREADY;

    FIFO_Periph dut(
        .*
    );

    always #5 PCLK = ~PCLK;

    initial begin
        PCLK       = 0;
        PRESET     = 1;
        #10 PRESET = 0;
        @(posedge PCLK);

        // write 1 in fwd
        PADDR      = 4;
        PWDATA     = 1;
        PWRITE     = 1;
        PSEL       = 1;
        PENABLE    = 1;
        @(posedge PCLK);
        @(posedge PCLK);

        
        wait(PREADY);
        PSEL       = 0;
        PENABLE    = 0;
        
        @(posedge PCLK);
        @(posedge PCLK);
        @(posedge PCLK);

        // write 2 in fwd
        PADDR      = 4;
        PWDATA     = 2;
        PWRITE     = 1;
        PSEL       = 1;
        PENABLE    = 1;
        @(posedge PCLK);
        @(posedge PCLK);

        
        wait(PREADY);
        PSEL       = 0;
        PENABLE    = 0;
        
        @(posedge PCLK);
        @(posedge PCLK);
        @(posedge PCLK);

        // write 3 in fwd
        PADDR      = 4;
        PWDATA     = 3;
        PWRITE     = 1;
        PSEL       = 1;
        PENABLE    = 1;
        @(posedge PCLK);
        @(posedge PCLK);

        
        wait(PREADY);
        PSEL       = 0;
        PENABLE    = 0;
        
        @(posedge PCLK);
        @(posedge PCLK);
        @(posedge PCLK);


        // write 4 in fwd
        PADDR      = 4;
        PWDATA     = 4;
        PWRITE     = 1;
        PSEL       = 1;
        PENABLE    = 1;
        @(posedge PCLK);
        @(posedge PCLK);

        
        wait(PREADY);
        PSEL       = 0;
        PENABLE    = 0;
        
        @(posedge PCLK);
        @(posedge PCLK);
        @(posedge PCLK);

        // write 5 in fwd
        PADDR      = 4;
        PWDATA     = 5;
        PWRITE     = 1;
        PSEL       = 1;
        PENABLE    = 1;
        @(posedge PCLK);
        @(posedge PCLK);

        
        // wait(PREADY);
        PSEL       = 0;
        PENABLE    = 0;
        
        @(posedge PCLK);
        @(posedge PCLK);
        @(posedge PCLK);
        
        // read 1 in fwd
        PADDR      = 4;
        PWRITE     = 0;
        PSEL       = 1;
        PENABLE    = 1;
        @(posedge PCLK);
        @(posedge PCLK);

        
        wait(PREADY);
        PSEL       = 0;
        PENABLE    = 0;
        
        @(posedge PCLK);
        @(posedge PCLK);
        @(posedge PCLK);

        // read 2 in fwd
        PADDR      = 4;
        PWRITE     = 0;
        PSEL       = 1;
        PENABLE    = 1;
        @(posedge PCLK);
        @(posedge PCLK);

        
        wait(PREADY);
        PSEL       = 0;
        PENABLE    = 0;
        
        @(posedge PCLK);
        @(posedge PCLK);
        @(posedge PCLK);
        $finish;
        end

endmodule

