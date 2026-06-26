/* uart receiver , receives the data,
fsm with states , IDLE,START,Read,PARITY,STOP*/

module uart_rx(
    input clk_50,
	 input rst,baud_tick,
    input rx,osm_sel,URRST,LOOP,RTS,PEN,STB,EPS,FREE,
	 input [1:0] WLS,
	 input [7:0]tx_data,
    output reg [7:0] rx_msg,
    output reg rx_parity,
    output reg rx_complete,
    output reg parity_error,
	 output reg framing_error,
	 output reg BI
);

 // states declaration
localparam IDLE = 3'b000;
localparam START = 3'b001;
localparam READ_BIT = 3'b010;
localparam PARTIY_BIT = 3'b011;
localparam STOP = 3'b100;

reg [2:0] state;      
reg [8:0] sample;      
reg [2:0] data_bit_recieved;
reg [7:0] r_rx_msg;
reg r_rx_parity;
wire c_rx_parity;
reg [2:0] FE;       // framing error 
wire [8:0] SAMPLE_CNT;
reg [2:0] bit_lenght;

assign SAMPLE_CNT = (!osm_sel)? 9'd15:9'd12;  // oversampling select

assign c_rx_parity = (EPS)? (^r_rx_msg):~(^r_rx_msg);    // parity calculation based on parity type

always @(posedge clk_50) begin
	case(WLS)                       // selecting word lenght
		2'b00:bit_lenght <= 3'd4;
		2'b01:bit_lenght <= 3'd5;
		2'b10:bit_lenght <= 3'd6;
		2'b11:bit_lenght <= 3'd7;
	endcase
end

always@(posedge clk_50 or negedge rst)begin
	 if (!rst) begin
		 rx_msg <= 0;
		 rx_parity <= 0;
		 rx_complete <= 0;
		 state <= IDLE;
		 sample <= 0;
		 parity_error <=0;
		 framing_error <=0;
		 FE<=0;
		 data_bit_recieved <= 0;
		 BI<=0;
	 end
	 else if(!URRST || ((state == IDLE) && !FREE)) begin 
		 state <= IDLE;
	 end else begin
	 if(LOOP)                      // loopback mode
			rx_msg <= tx_data; 
 
		 case(state)
			  IDLE:begin
				 sample <=0;
			    r_rx_parity <=0;
				 rx_complete <= 0;
				 parity_error <=0;
				 framing_error <=0;
				 FE <=0;
				 BI<=0;
				 if(rx == 0) begin 
					  state <= START;
				 end
				 else begin
					  state <= IDLE;
				 end
			  end
			  START:begin
				 if(baud_tick)begin
					if(sample == SAMPLE_CNT+1/2)begin  // sampling at middle of the bit
						  if(rx == 0) begin
						  		sample <=0;
								FE <= FE+1;
								state <= READ_BIT;
						  end
						  else begin
								state <= IDLE;
						  end
					end else begin
						sample <= sample + 1;
					end
				 end
				 else begin
					  state <= START;
				 end
			  end
			  READ_BIT:begin
				  if(baud_tick)   begin
				  		sample <= sample + 1;
						if(sample == SAMPLE_CNT)begin
							sample <=0;
								r_rx_msg <= {rx, r_rx_msg[7:1]};        // data reception
							if(data_bit_recieved == bit_lenght)begin
								 data_bit_recieved <= 0;
								 FE <= FE+1;
								 if(PEN)                        // parity enable check
									state <= PARTIY_BIT;
								 else
									state <= STOP;
							end
							else begin
								 data_bit_recieved <= data_bit_recieved + 1;
								 state <= READ_BIT;
							end
						end else begin
							sample <= sample +1;
						end
				  end
			  end
			  PARTIY_BIT: begin
				  if(baud_tick) begin
					if(sample == SAMPLE_CNT)begin
					  sample <= 0;
					  r_rx_parity <= rx;
						  if(c_rx_parity == rx) begin    // parity check
								FE <= FE+1;
								state <= STOP;
						  end
						  else begin
								r_rx_msg <= 8'h3F;
								parity_error <= 1;
								FE <= FE+1;
								state <= STOP;
							end
						end else begin
							sample <= sample +1;
						end
				  end
			  end
			  STOP:begin
					if(baud_tick)begin
						 rx_parity <= r_rx_parity;
						 rx_msg <= r_rx_msg;
						 framing_error <=(FE == 3)? 0:1; 
						 if((rx==0) && (r_rx_msg==8'h00))
							BI <=1;                            // break indicator
						 state <= IDLE;
						 if(RTS)                              // request to send
							rx_complete <= 1;   
					end
			  end
		 endcase
	end
end

endmodule