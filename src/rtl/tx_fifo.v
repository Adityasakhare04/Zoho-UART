/*tx fifo */

module tx_fifo(
input [7:0]data_in,
input tx_done,
input clk,rst,
input wr_en,st_en,clear_fifo,
input [1:0] FIFOEN,RXFIFTL,
output reg [7:0] tx_data,
output reg fifo_full,fifo_empty,
output wire thre,
output wire temt
);

reg [7:0] THR [0:15];
reg [4:0] count;
reg [4:0] bytes;
reg [3:0] wr_ptr;
reg [3:0] rd_ptr;

integer i;

assign thre = ((FIFOEN ==0 && THR [0] ==8'bx) || (FIFOEN == 2'b11 && fifo_empty))?1:0;                             // thr empty
assign temt = ((FIFOEN ==0 && (THR[0] ==8'bx && tx_data==8'bx)) || (FIFOEN == 2'b11 && (tx_data==8'bx && fifo_empty)))?1:0; //transmitter empty

always@(posedge clk or negedge rst)begin
	if(!rst)begin
		bytes <=0;
	end else begin
		case(RXFIFTL)           // fifio trigger level
			2'b00:	bytes <=1;
			2'b01:	bytes <=4;
			2'b10:	bytes <=8;
			2'b11:	bytes <=14;
		endcase
	end
end

always @(posedge clk or negedge rst)begin
    if(!rst)begin
        tx_data <= 0;
        wr_ptr <= 0;
        rd_ptr <= 0;
        count <= 0;
        fifo_full <= 0;
        fifo_empty <= 1;
    end 
	 else if (FIFOEN == 2'b11) begin   // fifo mode enable
		  if(clear_fifo)begin           // clear fifo
			  wr_ptr <= 0;
			  rd_ptr <= 0;
			  count <= 0;
			  fifo_full <= 0;
			  fifo_empty <= 1;
			  for(i=0;i<16;i=i+1)begin
					THR[i] <=0;
			  end
		  end
		  else begin
            if((!fifo_full) && st_en)begin // storing data in fifo
                THR[wr_ptr] <= data_in;
                wr_ptr <= wr_ptr + 1;
                count <= count + 1;
            end
				
            if(wr_en)begin                    // writing data of fifo
                tx_data <= THR[rd_ptr];
                rd_ptr <= rd_ptr + 1;
                count <= count - 1;
            end


			fifo_full  <= (count >= bytes);
			fifo_empty <= (count == 0);
		  end 
	end
	else begin                                // non fifo mode
			tx_data <= data_in;
	 end
end

endmodule