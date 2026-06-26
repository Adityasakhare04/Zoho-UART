/*rx fifo */

module rx_fifo(
input [7:0] data_in,
input clk,rst,
input wr_en,rd_en,clear_fifo,
input [1:0] FIFOEN,RXFIFTL,

output reg [7:0] data_out,
output reg fifo_full,
output reg fifo_empty,
output wire OE,
output wire DR,Char_tout
);

reg [7:0] fifo [0:15];
reg [7:0] rbr;
reg [3:0] wr_ptr;
reg [3:0] rd_ptr;
reg [4:0] count;
reg [4:0] bytes;
reg [10:0] cnt;

integer i;

assign DR = ((FIFOEN == 0 && rbr != 8'bx)||(FIFOEN == 2'b11 && !fifo_empty))?1:0;         // data ready
assign OE = (fifo_full && wr_en);          																// overrun error
assign Char_tout = (cnt >= 11'd1736 && !fifo_full && !fifo_empty);								// character timeout 

always@(posedge clk or negedge rst)begin
	if(!rst)begin
		bytes <=0;
	end else begin
		case(RXFIFTL)                        // fifo trigger level
			2'd0:	bytes <=1;
			2'd1:	bytes <=4;
			2'd2:	bytes <=8;
			2'd3:	bytes <=14;
		endcase
	end
end

always @(posedge clk or negedge rst)begin
    if(!rst)begin
        data_out <= 0;
		  rbr <=0;
        wr_ptr <= 0;
        rd_ptr <= 0;
        count <= 0;
        fifo_full <= 0;
        fifo_empty <= 1;
    end else if(FIFOEN == 2'b11)begin   // fifo mode enable 
			if(clear_fifo)begin            // clear fifo
				  wr_ptr <= 0;
				  rd_ptr <= 0;
				  count <= 0;
				  fifo_full <= 0;
				  fifo_empty <= 1;
				  for(i=0;i<16;i=i+1)begin
						fifo[i] <=0;
				  end
			 end else begin
			 cnt <= cnt+1;
				  if(wr_en && !fifo_full)begin    //writing data to fifo 
						fifo[wr_ptr] <= data_in;
						wr_ptr <= wr_ptr + 1;
						count <= count + 1;
						cnt <=0;
				  end
				  
				  if(rd_en && !fifo_empty)begin   // reading data of fifo
						data_out <= fifo[rd_ptr];
						rd_ptr <= rd_ptr + 1;
						count <= count - 1;
						cnt <=0;
				  end

				  fifo_full  <= (count >= bytes);
				  fifo_empty <= (count == 0);
			 end
		end else begin
			data_out <= data_in;  // non fifo mode
	end
end

endmodule