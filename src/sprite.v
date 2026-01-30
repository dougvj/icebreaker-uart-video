
`default_nettype none // Strictly enforce all nets to be declared

module sprite
(
  input wire clk_dot,
  input wire [15:0] x,
  input wire [15:0] y,
  input wire [15:0] spr_pos_x,
  input wire [15:0] spr_pos_y,
  input wire [15:0] pixel_size,
  input wire new_line,
  output reg [23:0] rgb_out,
  output reg spr_hit,
);
  parameter SIZE_X=16;
  parameter SIZE_Y=32;
  parameter SPRITE_DATA="assets/mario.mem";
  parameter SPRITE_PAL="assets/mario.pal.mem";

wire [15:0] image_x;
wire [15:0] image_y;
reg [23:0] sub_px_x;
reg [23:0] sub_px_y;
reg rendering_x;
reg rendering_y;
reg [7:0] spr_mem [0:(SIZE_X * SIZE_Y)-1];
//reg [7:0] spr_mem [0:16383];
reg [23:0] spr_pal [0:255];
initial begin
  $readmemh(SPRITE_DATA, spr_mem);
  $readmemh(SPRITE_PAL, spr_pal);
end

assign image_x = sub_px_x[23:8];
assign image_y = sub_px_y[23:8];

//Temporary storage. Is there some kind of convention to be integer?
integer pixel;


always @ (posedge clk_dot ) begin: proc_out_image
  if (spr_pos_x == x) begin
    sub_px_x <= 0;
    rendering_x <= 1;
  end else begin
    sub_px_x <= sub_px_x + pixel_size;
    if (image_x >= SIZE_X-1) begin
      rendering_x <= 0;
    end
  end
  if (new_line == 1) begin
    if (spr_pos_y == y) begin
      sub_px_y <= 0;
      rendering_y <= 1;
    end else begin
      sub_px_y <= sub_px_y + pixel_size;
      if (image_y >= SIZE_Y-1) begin
        rendering_y <= 0;
      end
    end
  end

  if (rendering_x && rendering_y) begin
    //Temporary
    pixel = spr_mem[image_y * SIZE_X + image_x];
    spr_hit <= pixel != 0;
    rgb_out <= spr_pal[pixel];
  end else begin
    rgb_out <= 0;
    spr_hit <= 0;
  end
end

endmodule
