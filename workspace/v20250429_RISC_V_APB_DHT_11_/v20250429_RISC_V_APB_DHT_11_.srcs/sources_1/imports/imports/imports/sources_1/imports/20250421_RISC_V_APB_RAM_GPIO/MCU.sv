`timescale 1ns / 1ps

module MCU (
    input  logic       clk,
    input  logic       reset,
    //GPIO
    inout  logic [7:0] GPIOA,
    inout  logic [7:0] GPIOB,
    inout  logic [7:0] GPIOC,
    inout  logic [7:0] GPIOD,
    inout  logic [3:0] GPIOE,
    //FND
    output logic [3:0] fndCom,
    output logic [7:0] fndFont,
    //DHT11_sensor
    inout  logic       dht_io,
    //Distance_sensor
    output logic       sensor_trigger,
    input  logic       sensor_signal,
    //UART
    input  logic       rx,
    output logic       tx
);
    // global signals
    logic        PCLK;
    logic        PRESET;
    // APB Interface Signals
    logic [31:0] PADDR;
    logic [31:0] PWDATA;
    logic        PWRITE;
    logic        PENABLE;
    logic        PSEL_RAM;

    logic        PSEL_GPIOA;
    logic        PSEL_GPIOB;
    logic        PSEL_GPIOC;
    logic        PSEL_GPIOD;
    logic        PSEL_GPIOE;

    logic        PSEL_FND;
    logic        PSEL_DHT11;
    logic        PSEL_DIST;
    logic        PSEL_UART;
    logic        PSEL_TIM;

    logic [31:0] PRDATA_RAM;
    logic [31:0] PRDATA_GPIOA;
    logic [31:0] PRDATA_GPIOB;
    logic [31:0] PRDATA_GPIOC;
    logic [31:0] PRDATA_GPIOD;
    logic [31:0] PRDATA_GPIOE;
    logic [31:0] PRDATA_FND;
    logic [31:0] PRDATA_DHT11;
    logic [31:0] PRDATA_DIST;
    logic [31:0] PRDATA_UART;
    logic [31:0] PRDATA_TIM;

    logic        PREADY_RAM;
    logic        PREADY_GPIOA;
    logic        PREADY_GPIOB;
    logic        PREADY_GPIOC;
    logic        PREADY_GPIOD;
    logic        PREADY_GPIOE;
    logic        PREADY_FND;
    logic        PREADY_DHT11;
    logic        PREADY_DIST;
    logic        PREADY_UART;
    logic        PREADY_TIM;

    // CPU - APB_Master Signals
    // Internal Interface Signals
    logic        transfer;  // trigger signal
    logic        ready;

    logic [31:0] addr;
    logic [31:0] wdata;
    logic [31:0] rdata;
    logic        write;  // 1:write, 0:read

    logic        dataWe;
    logic [31:0] dataAddr;
    logic [31:0] dataWData;
    logic [31:0] dataRData;

    // ROM Signals
    logic [31:0] instrCode;
    logic [31:0] instrMemAddr;

    assign PCLK = clk;
    assign PRESET = reset;
    assign addr = dataAddr;
    assign wdata = dataWData;
    assign dataRData = rdata;
    assign write = dataWe;

    rom U_ROM (
        .addr(instrMemAddr),
        .data(instrCode)
    );

    RV32I_Core U_Core (.*);

    APB_Master U_APB_Master (
        .*,
        .PSEL0 (PSEL_RAM),
        .PSEL1 (PSEL_GPIOA),
        .PSEL2 (PSEL_GPIOB),
        .PSEL3 (PSEL_GPIOC),
        .PSEL4 (PSEL_GPIOD),
        .PSEL5 (PSEL_GPIOE),
        .PSEL6 (PSEL_FND),
        .PSEL7 (PSEL_DHT11),
        .PSEL8 (PSEL_DIST),
        .PSEL9 (PSEL_UART),
        .PSEL10(PSEL_TIM),

        .PRDATA0 (PRDATA_RAM),
        .PRDATA1 (PRDATA_GPIOA),
        .PRDATA2 (PRDATA_GPIOB),
        .PRDATA3 (PRDATA_GPIOC),
        .PRDATA4 (PRDATA_GPIOD),
        .PRDATA5 (PRDATA_GPIOE),
        .PRDATA6 (PRDATA_FND),
        .PRDATA7 (PRDATA_DHT11),
        .PRDATA8 (PRDATA_DIST),
        .PRDATA9 (PRDATA_UART),
        .PRDATA10(PRDATA_TIM),

        .PREADY0 (PREADY_RAM),
        .PREADY1 (PREADY_GPIOA),
        .PREADY2 (PREADY_GPIOB),
        .PREADY3 (PREADY_GPIOC),
        .PREADY4 (PREADY_GPIOD),
        .PREADY5 (PREADY_GPIOE),
        .PREADY6 (PREADY_FND),
        .PREADY7 (PREADY_DHT11),
        .PREADY8 (PREADY_DIST),
        .PREADY9 (PREADY_UART),
        .PREADY10(PREADY_TIM)
    );

    ram U_RAM (
        .*,
        .PSEL  (PSEL_RAM),
        .PRDATA(PRDATA_RAM),
        .PREADY(PREADY_RAM)
    );

    GPIO_Periph U_GPIOA (
        .*,
        .PSEL     (PSEL_GPIOA),
        .PRDATA   (PRDATA_GPIOA),
        .PREADY   (PREADY_GPIOA),
        //export signals
        .inoutPort(GPIOA)
    );

    GPIO_Periph U_GPIOB (
        .*,
        .PSEL     (PSEL_GPIOB),
        .PRDATA   (PRDATA_GPIOB),
        .PREADY   (PREADY_GPIOB),
        //export signals
        .inoutPort(GPIOB)
    );

    GPIO_Periph U_GPIOC (
        .*,
        .PSEL     (PSEL_GPIOC),
        .PRDATA   (PRDATA_GPIOC),
        .PREADY   (PREADY_GPIOC),
        //export signals
        .inoutPort(GPIOC)
    );

    GPIO_Periph U_GPIOD (
        .*,
        .PSEL     (PSEL_GPIOD),
        .PRDATA   (PRDATA_GPIOD),
        .PREADY   (PREADY_GPIOD),
        //export signals
        .inoutPort(GPIOD)
    );

    GPIO_Periph U_GPIOE (
        .*,
        .PSEL     (PSEL_GPIOE),
        .PRDATA   (PRDATA_GPIOE),
        .PREADY   (PREADY_GPIOE),
        //export signals
        .inoutPort(GPIOE)
    );

    FndController_Periph U_FND (
        .*,
        .PSEL  (PSEL_FND),
        .PRDATA(PRDATA_FND),
        .PREADY(PREADY_FND),
        //
        .fndCom(fndCom),
        .fndFont(fndFont)
    );

    // FIFO_Periph U_FIFO (
    //     .*,
    //     .PSEL  (PSEL_FIFO),
    //     .PRDATA(PRDATA_FIFO),
    //     .PREADY(PREADY_FIFO)
    // );

    Timer_Periph U_TIMER (
        .*,
        .PSEL  (PSEL_TIMER),
        .PRDATA(PRDATA_TIMER),
        .PREADY(PREADY_TIMER)
    );

    DHT11_periph U_DHT11 (
        .*,
        .PSEL  (PSEL_DHT11),
        .PRDATA(PRDATA_DHT11),
        .PREADY(PREADY_DHT11),
        .dht_io(dht_io)
    );

    Dist_periph U_Dist_periph (
        .*,
        .PSEL(PSEL_DIST),
        .PRDATA(PRDATA_DIST),
        .PREADY(PREADY_DIST),
        //export signals
        .sensor_trigger(sensor_trigger),
        .sensor_signal(sensor_signal)
    );

    UART_periph U_UART_periph (
        .*,
        .PSEL   (PSEL_UART),
        .PRDATA (PRDATA_UART),
        .PREADY (PREADY_UART),
        // UART external interface
        .rx     (rx),
        .tx     (tx)
    );
endmodule
