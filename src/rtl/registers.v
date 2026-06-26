/* register module contains all internal registers
used by uart*/

module registers (
input clk,rst,

// divisor
input [31:0] dll,dlh,

// ier
input [31:0]ier_data,


//fcr
input [31:0] fcr_data,
output wire [1:0] RXFIFTL,
output wire TXCLR,
output wire RXCLR,

// baudgen
input  wire [7:0]  DLL,
input  wire [7:0]  DLH,
output reg bclk_tick,

//iir
input thr_empty,rx_data,rx_line_status,char_timeout,
output wire [1:0]FIFOEN,

//lcr
input [31:0] lcr_data,
output wire BC,EPS,PEN,STB,
output wire [1:0] WLS,

//mcr 
input [31:0] mcr_data,


output wire LOOP,
output wire RTS,

//lsr

input DR_INPUT,            // DR
input overrun_error,       // OE
input parity_error,        // PE
input framing_error,       // FE
input break_interrupt,     // BI
input tx_empty,            // TEMT

input lsr_rd_en,           


// msr
input cts, dsr, ri, dcd,


//scr
input [7:0] data_in,


//pwrmgmt
input [31:0] pwr,
output wire UTRST,URRST,FREE,

//mdr
input [31:0] osm_sel,
output wire OSM_SEL

);

reg [31:0] revid1,revid2;

wire [7:0] scr_dout;
wire RXFIFOE,TEMT,THRE,BI,FE,PE,OE,DR;
wire [2:0] INTID;
wire IPEND;
wire CD, RI, DSR, CTS,DCD, TERI, DDSR, DCTS;
wire SP;
wire FIFOEN_FCR;
wire DMAMODE1;
wire EDSSI,ELSI,ETBEI,ERBI;
wire AFE;
wire[7:0] dll_out,dlh_out;
wire DLAB;

// divisor

reg [31:0] DLL_1,DLH_1;
assign dll_out = DLL[7:0];	// lsb part
assign dlh_out = DLH[7:0]; // msb part

always@(posedge clk or negedge rst)begin
	if(!rst) begin
		DLL_1 <=0;
		DLH_1 <=0;
	end else begin
		DLL_1[7:0] <= dll[7:0];
		DLH_1[7:0] <= dlh[7:0];
	end
end

// ier

reg [31:0] ier;

assign EDSSI= ier[3];   // modem status interrupt
assign ELSI = ier[2];   // receiver line status interrupt
assign ETBEI= ier[1];   // thr empty interrupt
assign ERBI = ier[0];   // receiver data available interrupt

always@(posedge clk or negedge rst)begin
	if(!rst)begin
		ier<=0;
	end else begin
		if(!DLAB)
		ier[2:0] <= ier_data[2:0];
	end
end

//fcr
reg [31:0] fcr;

assign RXFIFTL = fcr[7:6];    // fifo trigger level
assign Reserved = fcr[5:4];   // reserved
assign DMAMODE1 = fcr[3];     // enable if fifo's are enable
assign TXCLR = fcr_data[2];   // clear tx fifo
assign RXCLR = fcr_data[1];   // clear rx fifo 
assign FIFOEN_FCR = fcr[0];       // enable or disable the fifo

always@(posedge clk or negedge rst)begin
	if(!rst)begin
		fcr <=0;
	end else begin
		fcr[7:6] <= fcr_data[7:6];
		fcr[5:4] <=0;
		fcr[3] <=fcr_data[3];
		fcr[2] <=fcr_data[2];
		fcr[1] <=fcr_data[1];
		fcr[0] <=fcr_data[0];
	end
end

//baudgen

reg [15:0] baud_cnt;
reg [15:0] DIVISOR;

always@(posedge clk or negedge rst) begin
    if (!rst) begin
        baud_cnt  <= 0;
        bclk_tick <= 0; 
    end 
    else begin
	 	case(OSM_SEL)      // oversampling
			0:DIVISOR <= ({DLH,DLL}) >> 4;   // 16x
			1:DIVISOR <= (({DLH,DLL})*315) >> 12; // 13x
		endcase
        if (baud_cnt == DIVISOR-1) begin
            baud_cnt  <= 0;
            bclk_tick <= 1;     // baud clk tick
        end 
        else begin
            baud_cnt  <= baud_cnt + 1;
            bclk_tick <= 0;
        end
    end
end

//iir

reg [31:0] iir;
assign FIFOEN = iir[7:6];    // fifo enable 
assign Reserved = iir[5:4];
assign INTID = iir[3:1];     // interrupt ID
assign IPEND = iir[0];       // interrupt pending

always@(posedge clk or negedge rst)begin
	if(!rst)begin
		iir <=0;
	end else begin
		iir[7:6] <= (FIFOEN_FCR)? 2'b11:2'b00;   
		iir[5:4] <= 0;
		iir[0] <= ((ELSI && rx_line_status) || (ERBI && (rx_data || char_timeout)) || (ETBEI && thr_empty)) ?0 :1;
		if(ELSI && rx_line_status)
			iir[3:1] <= 3'd3;
		else if (ERBI && rx_data)
			iir[3:1] <= 3'd2;
		else if (ERBI && char_timeout)
			iir[3:1] <= 3'd6;
		else if (ETBEI && thr_empty)
			iir[3:1] <= 3'd1;
		else 
			iir[3:1] <= 0;
	end
end

//lcr

reg [31:0]lcr;

assign DLAB = lcr[7];	// divisor latch acess bit (always 0)
assign BC = lcr[6];		// break control tx is reset
assign SP = lcr[5];		// stick parity
assign EPS = lcr[4];		// even parity select
assign PEN = lcr[3];		// parity enable
assign STB = lcr[2];		// stop bit select
assign WLS = lcr[1:0];	// word lenght select

always@(posedge clk or negedge rst)begin
	if(!rst)begin
		lcr <=0;
	end else begin
		lcr[7:0] <= lcr_data[7:0];
	end
end

//mcr
reg [31:0] mcr;

assign AFE  = mcr[5];	// autoflow enable
assign LOOP = mcr[4];   // tx,rx,uart
assign OUT2 = 0;
assign OUT1 = 0;
assign RTS  = mcr[1] && AFE; // request to send 

always @(posedge clk or negedge rst) begin
    if(!rst)
        mcr <= 0;
    else begin
        mcr[5]   <= mcr_data[5];    
        mcr[4]   <= mcr_data[4];    
        mcr[3]   <= 0;    
        mcr[2]   <= 0;    
        mcr[1]   <= mcr_data[1]; // both cts & rts are enabled    
        mcr[0]   <= 1'b0;
    end
end

//lsr
reg [31:0] lsr;

assign RXFIFOE = lsr[7];	// fifo error
assign TEMT = lsr[6];		// tsr empty 
assign THRE = lsr[5];		// thr empty
assign BI = lsr[4];			// break indicator
assign FE = lsr[3];			// framing error
assign PE = lsr[2];			// parity error
assign OE = lsr[1];			// overrun error
assign DR = lsr[0];			// data ready 

always @(posedge clk or negedge rst) begin
    if(!rst) begin
        lsr <=0;
    end else begin
        lsr[0] <= (DR_INPUT)?1:0;      // DR
        lsr[1] <= overrun_error;       // OE
        lsr[2] <= parity_error;        // PE
        lsr[3] <= framing_error;       // FE
        lsr[4] <= break_interrupt;     // BI
        lsr[5] <= thr_empty;           // THRE
        lsr[6] <= tx_empty;            // TEMT
        lsr[7] <= (BI || PE || FE);    // RXFE
    end
end

//msr


reg [31:0] msr;

reg cts_d, dsr_d, ri_d, dcd_d;

assign CD   = msr[7];	// carrier detect
assign RI   = msr[6];	// ring indicator
assign DSR  = msr[5];	// data set ready 
assign CTS  = msr[4];	// clear to send

assign DCD  = msr[3];	// data carrier detect
assign TERI = msr[2];	// trailing edge of RI 
assign DDSR = msr[1];	// change in dsr
assign DCTS = msr[0];	// change in cts

always @(posedge clk or negedge rst) begin
    if(!rst) begin
        msr <= 8'b0;
        {cts_d, dsr_d, ri_d, dcd_d} <= 4'b0;
    end 
    else begin
        msr[7] <= dcd;
        msr[6] <= ri;
        msr[5] <= dsr;
        msr[4] <= cts;

        msr[0] <= (cts ^ cts_d);             
        msr[1] <= (dsr ^ dsr_d);            
        msr[2] <= (~ri & ri_d);              
        msr[3] <= (dcd ^ dcd_d);             

        cts_d <= cts;
        dsr_d <= dsr;
        ri_d  <= ri;
        dcd_d <= dcd;
    end
end

//scr

reg [31:0] scr;
assign scr_dout = scr[7:0];

always@(posedge clk or negedge rst)begin
	if(!rst)begin
		scr<=0;
	end else begin
			scr[7:0]<= data_in;
	end
end

//pwrmgmt

reg[31:0] pwr_mgmt;
assign UTRST = pwr_mgmt[14];
assign URRST = pwr_mgmt[13];
assign FREE = pwr_mgmt[0];

always@(posedge clk or negedge rst)begin
	if(!rst)begin
		pwr_mgmt<=0;
	end else begin
		pwr_mgmt[14] <= pwr[14];
		pwr_mgmt[13] <= pwr[13];
		pwr_mgmt[12:1] <= 1;
		pwr_mgmt[0] <= pwr[0];
	end
end

//mdr
reg [31:0]mdr;
assign OSM_SEL = mdr[0];
always@(posedge clk or negedge rst)begin
	if(!rst)begin
		mdr<=0;
	end else begin
		mdr[0] <= osm_sel[0];
	end
end

// revid
always @(posedge clk or negedge rst)begin
	if(!rst)begin
		revid1<=0;
		revid2<=0;
	end else begin
		revid1 <= 31'h1102_0002;
		revid2 <= 0;
	end
end
endmodule