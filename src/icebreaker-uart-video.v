/* ****************************************************************************
-- (C) Copyright 2017 Kevin M. Hubbard @ Black Mess Labs - All rights reserved.
-- Source file: top.v
-- Date:        December 2017
-- Author:      khubbard
-- Description: Spartan3 Test Design
-- Language:    Verilog-2001 and VHDL-1993
-- Simulation:  Mentor-Modelsim
-- Synthesis:   Xilinst-XST
-- License:     This project is licensed with the CERN Open Hardware Licence
--              v1.2.  You may redistribute and modify this project under the
--              terms of the CERN OHL v.1.2. (http://ohwr.org/cernohl).
--              This project is distributed WITHOUT ANY EXPRESS OR IMPLIED
--              WARRANTY, INCLUDING OF MERCHANTABILITY, SATISFACTORY QUALITY
--              AND FITNESS FOR A PARTICULAR PURPOSE. Please see the CERN OHL
--              v.1.2 for applicable Conditions.
--
-- 3b Module - Facing module pins
--      -------------------------------
--     | 1-GRN 3-CLK 5-HS  7-NC GND 3V |
--     | 0-RED 2-BLU 4-DE  6-VS GND 3V |
--  ___|_______________________________|___
-- |    BML HDMI 3b color PMOD board       |
--  ---------------------------------------
--      pmod_*_*<0> = red
--      pmod_*_*<1> = green
--      pmod_*_*<2> = blue
--      pmod_*_*<3> = pixel_clock
--      pmod_*_*<4> = data_enable
--      pmod_*_*<5> = hsync
--      pmod_*_*<6> = vsync
--      pmod_*_*<7> = nc
--
--
--
-- 12b Module - Facing module pins
--      ----------------------------        ----------------------------
--     | 1-R3 3-R1 5-G3 7-G1 GND 3V |      | 1-B3 3-ck 5-B0 7-HS GND 3V |
--     | 0-R2 2-R0 4-G2 6-G0 GND 3V |      | 0-B2 2-B1 4-DE 6-VS GND 3V |
--  ___|____________________________|______|____________________________|__
-- |       BML HDMI 12b color PMOD board                                   |
--  -----------------------------------------------------------------------
--       pmod_*_*<0> = r[2]                    pmod_*_*<0> = b[2]
--       pmod_*_*<1> = r[3]                    pmod_*_*<1> = b[3]
--       pmod_*_*<2> = r[0]                    pmod_*_*<2> = b[1]
--       pmod_*_*<3> = r[1]                    pmod_*_*<3> = ck
--       pmod_*_*<4> = g[2]                    pmod_*_*<4> = de
--       pmod_*_*<5> = g[3]                    pmod_*_*<5> = b[0]
--       pmod_*_*<6> = g[0]                    pmod_*_*<6> = vs
--       pmod_*_*<7> = g[1]                    pmod_*_*<7> = hs
--
-- Revision History:
-- Ver#  When      Who      What
-- ----  --------  -------- ---------------------------------------------------
-- 0.1   12.14.17  khubbard Creation
-- ***************************************************************************/
`default_nettype none // Strictly enforce all nets to be declared

module top
(
  input  CLK,
  output LEDR_N, // on board red
  output LEDG_N, // on board green
  output LED1,
  output LED2,
  output LED3,
  output LED4,
  output LED5,
  output [2:0] LED_RGB,
  output TX,
  input BTN1,
  input BTN2,
  input BTN3,
  input BTN_N, // user button aka reset
  input RX,

  output P1A1, P1A2, P1A3, P1A4, P1A7, P1A8, P1A9, P1A10,
  output P1B1, P1B2, P1B3, P1B4, P1B7, P1B8, P1B9, P1B10


);// module top


  wire          reset_loc;
  wire          clk_40m_tree;
  wire          clk_12m;
  reg  [29:0]   led_cnt;
  reg  [29:0]   led_cnt_p1;
  reg  [29:0]   frame_cnt;
  wire          vga_de;
  wire          vga_ck;
  wire          vga_hs;
  wire          vga_vs;
  wire [23:0]   vga_rgb;
  reg  [31:0]   random_num;
  wire [7:0]    r;
  wire [7:0]    g;
  wire [7:0]    b;
  reg           mode_bit;
  reg          ok_led_loc;


  assign reset_loc  = ~BTN_N;

//-----------------------------------------------------------------------------
// PLL.
//-----------------------------------------------------------------------------
SB_PLL40_2_PAD #(
  .DIVR(4'b0000),
  //39.4 ish
  .DIVF(7'b011001110),
  .DIVQ(3'b110),
  // 40MHz ish to be exact it is 39.750MHz
  /*.DIVF(7'b0110sdfasdf    100), // 39.750MHz
  .DIVQ(3'b100),*/
  // 60 MHz ish clock
  /*.DIVF(7'b01010000),
  .DIVQ(3'b100),
  */
  // 66 MHz ish clock
  /*
  .DIVF(7'b01011000),
  .DIVQ(3'b100),
  */
  .FILTER_RANGE(3'b001),
  .FEEDBACK_PATH("SIMPLE"),
  .DELAY_ADJUSTMENT_MODE_FEEDBACK("FIXED"),
  .FDA_FEEDBACK(4'b0000),
  .DELAY_ADJUSTMENT_MODE_RELATIVE("FIXED"),
  .FDA_RELATIVE(4'b0000),
  .SHIFTREG_DIV_MODE(2'b00),
  .PLLOUT_SELECT_PORTB("GENCLK"),
  .ENABLE_ICEGATE_PORTA(1'b0),
  .ENABLE_ICEGATE_PORTB(1'b0)
) pll_inst (
  .PACKAGEPIN(CLK),
  .PLLOUTGLOBALB(clk_40m_tree),
  .PLLOUTGLOBALA(clk_12m),
  .EXTFEEDBACK(),
  .DYNAMICDELAY(),
  .RESETB(1'b1),
  .BYPASS(1'b0),
  .LATCHINPUTVALUE(),
  //.LOCK(),
  //.SDI(),
  //.SDO(),
  //.SCLK()
);

//-----------------------------------------------------------------------------
// Flash an LED. Also control the VGA demos, toggle between color pattern and
// either a bouncing ball or moving lines.
//-----------------------------------------------------------------------------
always @ ( posedge clk_40m_tree or posedge reset_loc ) begin : proc_vga
 if ( reset_loc == 1 ) begin
   random_num   <= 32'd0;
   led_cnt      <= 30'd0;
   led_cnt_p1   <= 30'd0;
 end else begin
   random_num   <= random_num + 3;
   led_cnt_p1   <= led_cnt[29:0];
   led_cnt      <= led_cnt + 1;
 end // clk+reset
end // proc_led

always @ ( posedge vga_vs or posedge reset_loc) begin : proc_led
  if ( reset_loc == 1 ) begin
    ok_led_loc   <= 0;
    frame_cnt <= 0;
  end else begin
   /*if (led_cnt[29:27] == 3'd0 ) begin
     mode_bit <= BTN1;
   end else begin
     mode_bit <= 1 ^ BTN1;
   end*/
    mode_bit <= BTN1;
    if ( frame_cnt == 60 ) begin
      ok_led_loc <= ~ok_led_loc;
      frame_cnt <= 0;
    end else begin
      frame_cnt <= frame_cnt + 1;
    end
  end
end

assign LEDG_N = ok_led_loc;
assign LEDR_N = ~ok_led_loc;
/*assign LED1 = ~ok_led_loc;
assign LED2 = ok_led_loc;
assign LED3 = ok_led_loc;
assign LED4 = ok_led_loc;
assign LED5 = ok_led_loc;*/

// ----------------------------------------------------------------------------
// VGA Timing Generator
// ----------------------------------------------------------------------------
vga_core u_vga_core
(
  .fb_addr           (fb_addr),
  .fb_byte           (fb_byte),
  .show_pallete      ( BTN2                ),
  .reset             ( reset_loc           ),
  .random_num        ( random_num[31:0]    ),
  .color_3b          ( 1'b0                ),
  .mode_bit          ( mode_bit            ),
  .clk_dot           ( clk_40m_tree        ),
  .vga_active        ( vga_de              ),
  .vga_hsync         ( vga_hs              ),
  .vga_vsync         ( vga_vs              ),
  .vga_pixel_rgb     ( vga_rgb[23:0]       )
);
  assign r = vga_rgb[23:16];
  assign g = vga_rgb[15:8];
  assign b = vga_rgb[7:0];

// UART

reg uart_wr;
reg uart_rd;
reg [7:0] uart_byte;
wire [7:0] byte_in;
wire uart_rx_full;
wire uart_tx_ready;
wire uart_reset;
wire uart_debug;
wire uart_clk;
assign uart_reset = BTN2 | reset_loc;
assign LED_RGB[2:0] = {uart_clk, uart_clk, uart_clk};
uart fb_uart
(
  .reset (uart_reset),
  .clk (clk_12m),
  .rx (RX),
  .tx (TX),
  .rd (uart_rd),
  .wr (uart_wr),
  .tx_byte (uart_byte),
  .rx_byte (byte_in),
  .rx_full (uart_rx_full),
  .tx_ready (uart_tx_ready),
  .debug (uart_debug),
  .uart_clk (uart_clk),
);

assign LED1=TX;
assign LED2=RX;
assign LED3=uart_tx_ready;
assign LED4=uart_debug;

reg [7:0] str [0:7];
reg [2:0] str_count;
reg [17:0] sent_count;

initial begin
  $readmemh("str.mem", str);
end

reg [19:0] idle_count;
reg [7:0] fb_byte;
reg [16:0] fb_addr;
reg last_tx_ready = 0;
always @ (posedge clk_12m or posedge uart_reset) begin: proc_uart_tx
  if (uart_reset) begin
    last_tx_ready <= 0;
    idle_count <= 1;
    str_count <= 0;
    sent_count <= 0;
    fb_addr <= 0;
  end else begin
    if (uart_tx_ready && uart_rx_full) begin
      idle_count <= 1;
//      uart_byte <= byte_in;
      fb_byte <= byte_in;
      fb_addr <= fb_addr + 1;
 /*     uart_byte <= str[str_count];
      str_count <= str_count + 1; */

      sent_count <= sent_count + 1;
      if (byte_in == 'h20) begin
        LED5 = ~LED5;
      end
      uart_wr <= 0;
      uart_rd <= 1;
    end else begin
      if (idle_count == 0) begin
        fb_addr <= 0;
      end
      idle_count <= idle_count + 1;
      uart_wr <= 0;
      uart_rd <= 0;
    end
    last_tx_ready <= uart_tx_ready;
  end
end





// ----------------------------------------------------------------------------
// Assign the PMOD(s) pins
// ----------------------------------------------------------------------------
// Also add IO registers to minimize timing between lines and ensure we're
// properly aligned to the clock. Clock is output using a DDR flop and 180deg
// out of phase (rising edge in middle of data eye) to maximize setup/hold
// time margin.

SB_IO #(
  .PIN_TYPE(6'b01_0000)  // PIN_OUTPUT_DDR
) dvi_clk_iob (
  .PACKAGE_PIN (P1B2),
  .D_OUT_0     (1'b0),
  .D_OUT_1     (1'b1),
  .OUTPUT_CLK  (clk_40m_tree)
);

SB_IO #(
  .PIN_TYPE(6'b01_0100)  // PIN_OUTPUT_REGISTERED
) dvi_data_iob [14:0] (
  .PACKAGE_PIN ({P1A1,   P1A2,   P1A3,   P1A4,   P1A7,   P1A8,   P1A9,   P1A10,
                 P1B1,           P1B3,   P1B4,   P1B7,   P1B8,   P1B9,   P1B10}),
  .D_OUT_0     ({r[7],   r[5],   g[7],   g[5],   r[6],   r[4],   g[6],   g[4],
                 b[7],           b[4],   vga_hs, b[6],   b[5],   vga_de, vga_vs}),
  .OUTPUT_CLK  (clk_40m_tree)
);

endmodule // top.v
