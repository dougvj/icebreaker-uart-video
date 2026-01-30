module ram_64k  (
    input wire clk,
    input wire cs,
    input wire [3:0] we,
    input wire [13:0] addr,
    input wire [31:0] data_in,
    output     [31:0] data_out
);
    wire [3:0] maskwren1;
    assign maskwren1 = {we[1], we[1], we[0], we[0]};
    SB_SPRAM256KA spram_inst1 (
        .ADDRESS(addr),
        .DATAIN(data_in[15:0]),
        .MASKWREN(maskwren1),
        .WREN(|we),
        .CHIPSELECT(1'b1),
        .CLOCK(clk),
        .STANDBY(1'b0),
        .SLEEP(1'b0),
        .POWEROFF(1'b1),
        .DATAOUT(data_out[15:0])
    );
    wire [3:0] maskwren2;
    assign maskwren2 = {we[3], we[3], we[2], we[2]};
    SB_SPRAM256KA spram_inst2 (
        .ADDRESS(addr),
        .DATAIN(data_in[31:16]),
        .MASKWREN(maskwren2),
        .WREN(|we),
        .CHIPSELECT(cs),
        .CLOCK(clk),
        .STANDBY(1'b0),
        .SLEEP(1'b0),
        .POWEROFF(1'b1),
        .DATAOUT(data_out[31:16])
    );
endmodule

module ram_128k (
    input wire clk,
    input wire cs,
    input wire [3:0] we,
    input wire [14:0] addr,
    input wire [31:0] data_in,
    output     [31:0] data_out
);
  wire [31:0] b1_data_out;
  ram_64k bank1(
    .cs(addr[14]),
    .clk(clk),
    .we(we),
    .addr(addr[13:0]),
    .data_in(data_in),
    .data_out(b1_data_out),
  );
  wire [31:0] b2_data_out;
  ram_64k bank2(
    .cs(~addr[14]),
    .clk(clk),
    .we(we),
    .addr(addr[13:0]),
    .data_in(data_in),
    .data_out(b2_data_out),
  );
  assign data_out = addr[14] ? b1_data_out : b2_data_out;
endmodule
