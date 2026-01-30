
`default_nettype none // Strictly enforce all nets to be declared

module framebuffer
#(
  parameter SIZE_X=480,
  parameter SIZE_Y=270,
  parameter FB_PAL="assets/Seattle_6.pal.mem",
)
(
  input wire clk_dot,
  input wire [15:0] x,
  input wire [15:0] y,
  input wire [15:0] scroll_x,
  input wire [15:0] scroll_y,
  input wire [15:0] scaler,
  input wire new_line,
  input wire [31:0] fb_in_data,
  output reg [23:0] rgb_out,
  output fb_rds, //read strobe
  output [29:0] fb_addr,
);

wire [15:0] image_x;
wire [15:0] next_image_x;
wire [15:0] image_y;
reg [23:0] sub_px_x;
reg [23:0] next_sub_px_x;
reg [23:0] sub_px_y;
reg [29:0] last_fetch_addr;
reg [31:0] cur_image_px;
wire [1:0] cur_px_sel;
reg [23:0] pal [0:255];
initial begin
  $readmemh(FB_PAL, pal);
end

assign next_image_x = next_sub_px_x[23:8];
assign image_x = sub_px_x[23:8];
assign cur_px_sel = image_x[1:0];
assign image_y = sub_px_y[23:8];

integer pixel;

assign fb_addr = (image_y * SIZE_X + next_image_x) >> 2;
assign fb_rds = fb_addr != last_fetch_addr;
always @ (posedge clk_dot) begin: proc_out_image
  next_sub_px_x <= next_sub_px_x + scaler;
  sub_px_x <= next_sub_px_x;
  if (new_line == 1) begin
      sub_px_y <= sub_px_y + scaler;
      next_sub_px_x <= 0;
  end
  if (y == 0) begin
    sub_px_y <= 0;
  end
  if (image_y == SIZE_Y- 1) begin
    sub_px_y[23:8] <= 16'h00;
  end
  if (next_image_x == SIZE_X) begin
    next_sub_px_x[23:8] <= 16'h00;
  end
  last_fetch_addr <= fb_addr;
  // Latch the read strobe data
  if (fb_rds) begin
    cur_image_px <= fb_in_data;
  end
  case (cur_px_sel)
    2'b00: pixel <= cur_image_px[7:0];
    2'b01: pixel <= cur_image_px[15:8];
    2'b10: pixel <= cur_image_px[23:16];
    2'b11: pixel <= cur_image_px[31:24];
  endcase

  rgb_out <= pal[pixel];
end

endmodule
