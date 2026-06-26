/* uart transmitter , transmits the data,
fsm with states , IDLE,START,DATA,PARITY,STOP*/

module uart_tx (
    input clk_50,
	 input rst,baud_tick,osm_sel,
    input parity_type,tx_start,UTRST,LOOP,BC,PEN,STB,FREE,
	 input [1:0] WLS,
    input [7:0] data_received,
    output reg tx, tx_done
);

// states declaration
localparam START  = 3'd0;
localparam DATA   = 3'd1;
localparam PARITY = 3'd2;
localparam STOP   = 3'd3;
localparam IDLE   = 3'd4;

wire [8:0] SAMPLE_CNT;
assign SAMPLE_CNT = (!osm_sel)? 9'd15:9'd12; // oversampling select
reg [8:0] stop_bit;
reg [2:0] bit_lenght;


always @(posedge clk_50) begin
	case(STB)   // no of stopbit select
		0:stop_bit <= SAMPLE_CNT;
		1:begin
			case(WLS)       
				2'b00:stop_bit <= SAMPLE_CNT *(3/2);
				2'b01:stop_bit <= SAMPLE_CNT * 2;
				2'b10:stop_bit <= SAMPLE_CNT * 2;
				2'b11:stop_bit <= SAMPLE_CNT * 2;
			endcase
		end
	endcase
	
	case(WLS) // word lenght select ,5,6,7,8 bits
		2'b00:bit_lenght <= 3'd4;
		2'b01:bit_lenght <= 3'd5;
		2'b10:bit_lenght <= 3'd6;
		2'b11:bit_lenght <= 3'd7;
	endcase
end

reg [8:0] sample; 
reg [2:0] state;
reg [2:0] bit_index;
reg [7:0] data = 8'b00000000;

always @(posedge clk_50 or negedge rst) begin
	if (!rst) begin
		state <=IDLE;
		bit_index <=0;
		data <=data_received;
		tx <= 1;
      tx_done <= 0;
		sample <=0;
	end
	else if(!UTRST || BC || ((state == IDLE) && !FREE))begin
		state <= IDLE;
	end else	begin
		if(LOOP)   // loopback mode, tx = 1
			tx<=1;
		
		 case (state)
		 
			 IDLE: begin
				  tx_done <= 0;
				  bit_index <= 0;
				  tx <= 1;  
				  data <=0;
				  sample <=0;
				  if (tx_start) begin    
							data <= data_received; 
							tx <= 0;                
							state <= START;
				  end else begin
						state <= IDLE;
				  end
			 end

			 START : begin
				tx <= 0;
				if(baud_tick)begin
					if (sample == SAMPLE_CNT)begin
						sample <=0;
						state <= DATA;
					end else begin
						sample <= sample +1;
					end
				 end
			 end

			 DATA: begin
				if(baud_tick)begin
				tx <= data[bit_index];
					if(sample == SAMPLE_CNT)begin
						sample <=0;
							if (bit_index == bit_lenght) begin   // samples the data upto bit lenght
								bit_index <= 0;
								if(PEN)                           // check for parity enable
									state <= PARITY;
								else
									state <= STOP;                   
							end
							else
								bit_index <= bit_index + 1'b1;
					end else begin
						sample <= sample +1;
					end
				 end
			 end

			 PARITY: begin
				if(baud_tick)begin
				tx <= (parity_type)?(^data):~(^data);   // parity check 
					if(sample == SAMPLE_CNT)begin
						state <= STOP;
						tx <= 1;
						sample <=0;
					end else begin
						sample <= sample + 1;
					end
				end	
			 end

			 STOP: begin
				tx <= 1; 
				if(baud_tick)begin
					if(sample == stop_bit)begin  
						sample <=0;
						tx_done <= 1;
						state <= IDLE;
					end else begin
						sample <= sample +1;
					end
				end else begin
					state <= STOP;
				end
			 end   
		 endcase
	 end
end


endmodule