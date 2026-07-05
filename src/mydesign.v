// =====================================================================
// CS303 Term Project - Laboratory Countdown Timer
// Target : Tang Nano 9K  (GW1NR-9), 27 MHz system clock
// Format : MM:SS  (range 00:01 .. 99:59)
//
//   - UART'tan gelen ASCII '0'..'9' rakamlari soldan saga kaydirilir
//   - BTN0 (active-low) ile geri sayim baslar
//   - 00:00'a ulasinca durur
//   - sys_rst_n ile 00:00'a sifirlanir
//
// Not: SEC_MAX ve DEB_MAX parametreleri simulasyonda kucuk degerlerle
//      override edilerek hizli test imkani saglar. Sentezde varsayilan
//      degerler (27 MHz icin) kullanilir.
// =====================================================================
module mydesign #(
    parameter SEC_MAX = 27_000_000,  // 1 saniye = 27e6 cycle @ 27 MHz
    parameter DEB_MAX = 540_000      // ~20 ms debounce @ 27 MHz
)(
    input            CLK,
    input  [3:0]     SW,
    input  [3:0]     BT,        // BT[0] = BTN0 (active-low, pull-up)
    input            nRST,      // active-low reset
    output [3:0]     DISP3,     // MM tens  (leftmost)
    output [3:0]     DISP2,     // MM ones
    output [3:0]     DISP1,     // SS tens
    output [3:0]     DISP0,     // SS ones  (rightmost)
    output [7:0]     LED,
    output [5:0]     BOARD_LED,
    input            rx_valid,  // UART: bir byte hazir
    input  [7:0]     rx_byte    // UART: gelen byte
);

    // -----------------------------------------------------------------
    // Hane register'lari (her biri decimal 0..9)
    // -----------------------------------------------------------------
    reg [3:0] d3, d2, d1, d0;
    assign DISP3 = d3;
    assign DISP2 = d2;
    assign DISP1 = d1;
    assign DISP0 = d0;

    // -----------------------------------------------------------------
    // 1 saniyelik tick uretici
    // -----------------------------------------------------------------
    reg [24:0] sec_cnt;
    reg        sec_tick;

    always @(posedge CLK or negedge nRST) begin
        if (!nRST) begin
            sec_cnt  <= 25'd0;
            sec_tick <= 1'b0;
        end else if (sec_cnt == SEC_MAX - 1) begin
            sec_cnt  <= 25'd0;
            sec_tick <= 1'b1;
        end else begin
            sec_cnt  <= sec_cnt + 25'd1;
            sec_tick <= 1'b0;
        end
    end

    // -----------------------------------------------------------------
    // BTN0 senkronizasyon + debounce + dusen-kenar (basma) tespiti
    // -----------------------------------------------------------------
    reg [19:0] deb_cnt;
    reg        btn_s0, btn_s1, btn_stable;
    reg        btn_press;   // 1-cycle pulse, butona basildiginda

    always @(posedge CLK or negedge nRST) begin
        if (!nRST) begin
            btn_s0     <= 1'b1;
            btn_s1     <= 1'b1;
            btn_stable <= 1'b1;
            deb_cnt    <= 20'd0;
            btn_press  <= 1'b0;
        end else begin
            btn_s0    <= BT[0];     // iki flop ile metastability sync
            btn_s1    <= btn_s0;
            btn_press <= 1'b0;

            if (btn_s1 == btn_stable) begin
                deb_cnt <= 20'd0;   // giris stabil, sayaci sifirla
            end else begin
                deb_cnt <= deb_cnt + 20'd1;
                if (deb_cnt == DEB_MAX - 1) begin
                    deb_cnt    <= 20'd0;
                    btn_stable <= btn_s1;
                    // 1 -> 0 gecisi = basma
                    if (btn_stable == 1'b1 && btn_s1 == 1'b0)
                        btn_press <= 1'b1;
                end
            end
        end
    end

    // -----------------------------------------------------------------
    // 00:00 tespiti ve "running" durumu
    // -----------------------------------------------------------------
    wire at_zero = (d3 == 4'd0) && (d2 == 4'd0) &&
                   (d1 == 4'd0) && (d0 == 4'd0);

    reg running;
    always @(posedge CLK or negedge nRST) begin
        if (!nRST)
            running <= 1'b0;
        else if (at_zero)
            running <= 1'b0;       // 00:00'da dur
        else if (btn_press)
            running <= 1'b1;       // BTN0 -> basla
    end

    // -----------------------------------------------------------------
    // UART rx_valid yukselen kenar tespiti
    // -----------------------------------------------------------------
    reg  rx_valid_d;
    wire rx_new = rx_valid & ~rx_valid_d;
    wire is_digit = (rx_byte >= 8'h30) && (rx_byte <= 8'h39); // '0'..'9'

    always @(posedge CLK or negedge nRST) begin
        if (!nRST) rx_valid_d <= 1'b0;
        else       rx_valid_d <= rx_valid;
    end

    // -----------------------------------------------------------------
    // Ana hane mantigi
    //   - running degilken : UART rakam kaydirma (sag-> sol shift)
    //   - running iken     : her saniye MM:SS azalt (borrow ile)
    // -----------------------------------------------------------------
    always @(posedge CLK or negedge nRST) begin
        if (!nRST) begin
            d3 <= 4'd0; d2 <= 4'd0; d1 <= 4'd0; d0 <= 4'd0;
        end
        // ---- UART rakam girisi (sadece sayim yokken) ----
        else if (!running && rx_new && is_digit) begin
            d3 <= d2;
            d2 <= d1;
            d1 <= d0;
            d0 <= rx_byte[3:0];   // '0'=0x30 .. '9'=0x39 -> alt nibble 0..9
        end
        // ---- Geri sayim ----
        else if (running && sec_tick && !at_zero) begin
            if (d0 != 4'd0) begin
                d0 <= d0 - 4'd1;
            end
            else if (d1 != 4'd0) begin
                d0 <= 4'd9;
                d1 <= d1 - 4'd1;
            end
            else if (d2 != 4'd0) begin
                d0 <= 4'd9;
                d1 <= 4'd5;          // saniyeler 59'dan basla
                d2 <= d2 - 4'd1;
            end
            else begin               // d3 != 0 (at_zero degil)
                d0 <= 4'd9;
                d1 <= 4'd5;
                d2 <= 4'd9;
                d3 <= d3 - 4'd1;
            end
        end
    end

    // -----------------------------------------------------------------
    // Kullanilmayan cikislar
    // -----------------------------------------------------------------
    assign LED       = 8'b0;
    assign BOARD_LED = 6'b0;

endmodule
