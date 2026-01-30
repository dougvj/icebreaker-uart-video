
`default_nettype none // Strictly enforce all nets to be declared

module sprite
(
  input wire clk_dot,
  input wire [15:0] x,
  input wire [15:0] y,
  input wire [15:0] spr_pos_x,
  input wire [15:0] spr_pos_y,
  input wire new_line,
  output reg [23:0] rgb_out,
  output reg spr_hit,
);
  parameter SIZE_X=16;
  parameter SIZE_Y=32;
  parameter SPRITE_DATA="assets/mario_rgba.mem";
  parameter PIXEL_SIZE=13;

reg [15:0] image_x;
reg [15:0] image_y;
reg [19:0] stride_y;
reg [3:0] sub_px_x;
reg [3:0] sub_px_y;
//TODO see below
wire [31:0] rgba;
reg rendering_x;
reg rendering_y;
reg [31:0] spr_mem [0:(SIZE_X * SIZE_Y)-1];
initial begin
  $readmemh(SPRITE_DATA, spr_mem);
end


always @ (posedge clk_dot ) begin: proc_out_image
  if (spr_pos_x == x) begin
    image_x <= 0;
    sub_px_x <= 0;
    rendering_x <= 1;
  end else begin
    if (sub_px_x == PIXEL_SIZE - 1) begin
      image_x <= image_x + 1;
      sub_px_x <= 0;
    end else begin
      sub_px_x <= sub_px_x + 1;
    end
  end
  if (image_x == SIZE_X-1) begin
    rendering_x <= 0;
  end
  if (new_line == 1) begin
    if (spr_pos_y == y) begin
      image_y <= 0;
      stride_y <= 0;
      sub_px_y <= 0;
      rendering_y <= 1;
    end else begin
    if (sub_px_y == PIXEL_SIZE - 1) begin
      image_y <= image_y + 1;
      sub_px_y <= 0;
      stride_y <=  stride_y + SIZE_X;
    end else begin
      sub_px_y <= sub_px_y + 1;
    end
  end
    if (image_y == SIZE_Y-1) begin
      rendering_y <= 0;
    end
  end

  if (rendering_x && rendering_y) begin
    // I don't know how to assign spr_mem value to an identifier so I don't
    // have to repeat it in ane xpression. I guess that's what implicit nets
    // are for? But then that brings another set of problems
    rgba = spr_mem[stride_y  + image_x];
    spr_hit <= rgba[7:0] == 0 ? 0 : 1;
    rgb_out <= rgba[31:8];
  end else begin
    rgb_out <= 0;
    spr_hit <= 0;
  end
end

endmodule
