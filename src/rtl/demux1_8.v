module demux1_8(
input [31:0] data_bus,
input [2:0] sel,

output reg [31:0] bus1,bus2,bus3,bus4,bus5,bus6,bus7,bus8
);

always @(*) begin

case(sel)
  3'b000: bus1 = data_bus;
  3'b001: bus2 = data_bus;
  3'b010: bus3 = data_bus;
  3'b011: bus4 = data_bus;
  3'b100: bus5 = data_bus;
  3'b101: bus6 = data_bus;
  3'b110: bus7 = data_bus;
  3'b111: bus8 = data_bus;
endcase

end

endmodule