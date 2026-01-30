
`default_nettype none // Strictly enforce all nets to be declared

module uart
(
  input wire reset,
  input wire clk,
  input wire rx,
  input wr,
  input rd,
  input wire [7:0] tx_byte,
  output reg [7:0] rx_byte,
  output wire rx_full,
  output wire tx_ready,
  output reg tx,
  output reg debug,
  output reg uart_clk,
);
  parameter CLK_RATE=12000000;
//  parameter BAUD=300;
//  parameter BAUD=9600;
//    parameter BAUD=115200;
//  parameter BAUD=1843200;
  parameter BAUD=921600;
  reg [28:0] baud_counter;
  reg [28:0] clk_div;
  reg [6:0] rx_shift;
  // 10 bits  we can put in start and stop bit
  reg [9:0] tx_shift;
  reg [3:0] to_send;
  reg [3:0] to_recv;
  reg start_bit;
  reg _rx_full;
  reg _tx_ready;
  reg last_rx;
  assign rx_full = _rx_full && !rd;
  assign tx_ready = _tx_ready && !wr;

  always @ (posedge clk or posedge reset) begin: proc_uart
    if (reset == 1) begin
      clk_div = (CLK_RATE / BAUD) - 1;
      baud_counter = 0;
      rx_shift <= 0;
      tx_shift <= 0;
      to_send <= 0;
      to_recv <= 0;
      _rx_full <= 0;
      _tx_ready <= 0;
      rx_byte <= 0;
      last_rx <= 1;
      tx <= 1;
      start_bit <= 0;
      debug <= 0;
    end else begin
      last_rx <= rx;
      if (last_rx == 1 && rx == 0 && to_recv == 0 && !start_bit) begin
        // Base the baud counter on this edge
        baud_counter <= 0;
        // Got start bit
        start_bit <= 1;
      end else begin
        baud_counter <= baud_counter + 1;
        // Sample in the middle of the baud clk period
        if (baud_counter == clk_div/2) begin
          uart_clk <= 1;
          if (start_bit) begin
            if (rx == 0) begin
              to_recv <= 8;
            end
            start_bit <= 0;
          end else if (to_recv > 0) begin
            if (to_recv == 1) begin
              rx_byte <= {rx, rx_shift[6:0]};
              _rx_full <= 1;
            end else begin
              rx_shift <= {rx, rx_shift[6:1]};
            end
            to_recv <= to_recv - 1;
          end
        end else if (baud_counter == clk_div) begin
          baud_counter <= 0;
          uart_clk <= 0;
        end else if (baud_counter == 0) begin
          if (to_send > 0) begin
            tx <= tx_shift[0];
            tx_shift <= tx_shift >> 1;
            to_send <= to_send - 1;
            if (to_send == 1) begin
              _tx_ready <= 1;
            end
          end else begin
            _tx_ready <= 1;
          end
        end
      end
      if (wr == 1) begin
          tx_shift[9] <= 1; //stop bit
          tx_shift[8:1] <= tx_byte;
          tx_shift[0] <= 0; //start bit
          to_send <= 10;
          _tx_ready <= 0;
      end
      if (rd == 1) begin
        _rx_full <= 0;
      end
    end
  end
endmodule
