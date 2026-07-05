// =====================================================================
// CS303 Term Project - Top Level
// serial_template.v   (saglanan template'ten uyarlanmistir)
//
// Yerlesim:   [DISP3][DISP2] : [DISP1][DISP0]
//              MM_tens MM_ones  SS_tens SS_ones
// =====================================================================
module serial_template (
    input            sys_clk,    // 27 MHz
    input            sys_rst_n,  // active-low reset
    output [5:0]     bled,       // 6 board LED
    input  [3:0]     sw,
    input  [3:0]     btn,        // btn[0] = BTN0
    output [7:0]     led,        // gelen byte'in ASCII degerini gosterir
    output reg [7:0] seven,      // 7-seg veri + DP (seven[7])
    output reg [3:0] segment,    // hane secimi
    input            uart_rx
);

    parameter CLK_FRE  = 27;     // MHz
    parameter UART_FRE = 115200; // bps

    // -----------------------------------------------------------------
    // 7-segment LUT (common-cathode, segmentler active-high)
    // -----------------------------------------------------------------
    reg [6:0] hex2seven [15:0];

    // -----------------------------------------------------------------
    // Display multiplex sayaclari
    // -----------------------------------------------------------------
    reg [15:0] dispCounter;
    reg [1:0]  segCounter;

    // -----------------------------------------------------------------
    // UART sinyalleri
    // -----------------------------------------------------------------
    wire        rx_data_valid;
    wire        rx_data_ready;
    wire [7:0]  rx_data_byte;
    assign rx_data_ready = 1'b1;

    // -----------------------------------------------------------------
    // mydesign'dan gelen hane degerleri
    // -----------------------------------------------------------------
    wire [3:0] DISP3, DISP2, DISP1, DISP0;

    // -----------------------------------------------------------------
    // Timer cekirdegi
    // -----------------------------------------------------------------
    mydesign md1 (
        .CLK        (sys_clk),
        .SW         (sw),
        .BT         (btn),
        .nRST       (sys_rst_n),
        .DISP3      (DISP3),
        .DISP2      (DISP2),
        .DISP1      (DISP1),
        .DISP0      (DISP0),
        .LED        (),               // kullanilmiyor; led dogrudan UART'a bagli
        .BOARD_LED  (bled),
        .rx_valid   (rx_data_valid),
        .rx_byte    (rx_data_byte)
    );

    // -----------------------------------------------------------------
    // UART alici. rx_data dogrudan led'e -> tusa basinca ASCII gorunur
    // (odev kontrolu: '9' -> LED = 0011_1001)
    // -----------------------------------------------------------------
    uart_rx #(
        .CLK_FRE   (CLK_FRE),
        .BAUD_RATE (UART_FRE)
    ) uart_rx_inst (
        .clk           (sys_clk),
        .rst_n         (sys_rst_n),
        .rx_data       (rx_data_byte),
        .rx_data_valid (rx_data_valid),
        .rx_data_ready (rx_data_ready),
        .rx_pin        (uart_rx)
    );

    assign led = rx_data_byte;

    // -----------------------------------------------------------------
    // LUT init
    // -----------------------------------------------------------------
    initial begin
        hex2seven[0]  = 7'b0111111; // 0
        hex2seven[1]  = 7'b0000110; // 1
        hex2seven[2]  = 7'b1011011; // 2
        hex2seven[3]  = 7'b1001111; // 3
        hex2seven[4]  = 7'b1100110; // 4
        hex2seven[5]  = 7'b1101101; // 5
        hex2seven[6]  = 7'b1111101; // 6
        hex2seven[7]  = 7'b0000111; // 7
        hex2seven[8]  = 7'b1111111; // 8
        hex2seven[9]  = 7'b1101111; // 9
        hex2seven[10] = 7'b1110111; // A
        hex2seven[11] = 7'b1111100; // b
        hex2seven[12] = 7'b0111001; // C
        hex2seven[13] = 7'b1011110; // d
        hex2seven[14] = 7'b1111001; // E
        hex2seven[15] = 7'b1110001; // F
    end

    // -----------------------------------------------------------------
    // Display refresh sayaci (~103 Hz tam tarama, flicker yok)
    // -----------------------------------------------------------------
    always @(posedge sys_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) begin
            dispCounter <= 16'd0;
            segCounter  <= 2'd0;
        end else begin
            dispCounter <= dispCounter + 16'd1;
            if (dispCounter == 16'd0)
                segCounter <= segCounter + 2'd1;
        end
    end

    // -----------------------------------------------------------------
    // Segment surucu.  segCounter==2'b10 (MM ones) hanesinde DP yakilir,
    // bu da MM ile SS arasinda kolon (:) etkisi verir.
    // always @(*) -> sensitivity list uyarilari (EX3779) ortadan kalkar
    // -----------------------------------------------------------------
    always @(*) begin
        case (segCounter)
            2'b00: begin seven = {1'b0, hex2seven[DISP0]}; segment = 4'b0001; end
            2'b01: begin seven = {1'b0, hex2seven[DISP1]}; segment = 4'b0010; end
            2'b10: begin seven = {1'b1, hex2seven[DISP2]}; segment = 4'b0100; end // DP=kolon
            2'b11: begin seven = {1'b0, hex2seven[DISP3]}; segment = 4'b1000; end
        endcase
    end

endmodule
