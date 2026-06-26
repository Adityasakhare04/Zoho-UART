/* uart module contains Tx,Rx,Tx fifo,Rx Fifo*/

module uart(clk,
rst,UTRST,tx_start,
bclk_tick,EPS,
tx,LOOP,osm_sel,
rx_ip,URRST,parity_error,framing_error,rx_complete,
wr_en,st_en,data_in,
thr_empty,thre,temt,
FIFOEN,RXFIFTL,TXCLR,
rd_en,data_out,DR,RXCLR,RTS,BC,PEN,STB,WLS,FREE,
tx_done,OE,BI,Char_tout
);
input wire clk;
input wire rst;
input wire UTRST;
input wire URRST;
input wire tx_start;
input wire bclk_tick;
input wire EPS;
input wire LOOP;
input wire osm_sel;
input wire rx_ip;
input wire wr_en,st_en;
input wire [7:0]data_in;
input wire [1:0]FIFOEN;
input wire [1:0]RXFIFTL;
input wire RXCLR,TXCLR;
input wire rd_en;
input wire RTS;
input wire BC;
input wire PEN,STB;
input wire [1:0]WLS;
input wire FREE;

output wire tx;
output wire parity_error;
output wire framing_error;
output wire thr_empty;
output wire thre;
output wire temt;
output wire [7:0]data_out;
output wire DR;
output wire rx_complete;
output wire OE,BI,Char_tout;

wire rx;
output wire tx_done;
wire [7:0]tx_data;
wire [7:0] rx_msg; 

assign rx = (LOOP)?1'bz:rx_ip;   // loopback mode.


uart_tx transmitter(
 .clk_50(clk),
 .rst(rst),
 .UTRST(UTRST),
 .tx_start(tx_start),
 .baud_tick(bclk_tick),
 .parity_type(EPS),
 .data_received(tx_data),
 .tx(tx),
 .LOOP(LOOP),
 .tx_done(tx_done),
 .osm_sel(osm_sel),
 .BC(BC),
 .PEN(PEN),
 .STB(STB),
 .WLS(WLS),
 .FREE(FREE)
);

uart_rx receiver(
 .clk_50(clk),
 .rst(rst),
 .baud_tick(bclk_tick),
 .LOOP(LOOP),
 .rx(rx),
 .tx_data(tx_data),
 .rx_msg(rx_msg),
 .osm_sel(osm_sel),
 .URRST(URRST),
 .parity_error(parity_error),
 .rx_complete(rx_complete),
 .framing_error(framing_error),
 .RTS(RTS),
 .PEN(PEN),
 .STB(STB),
 .WLS(WLS),
 .EPS(EPS),
 .FREE(FREE),
 .BI(BI)
 );
 
  tx_fifo trans_fifo(
 .clk(clk),
 .rst(rst),
 .wr_en(wr_en),
 .st_en(st_en),
 .tx_done(tx_done),
 .data_in(data_in),
 .tx_data(tx_data),
 .fifo_empty(thr_empty),
 .thre(thre),
 .temt(temt),
 .FIFOEN(FIFOEN),
 .RXFIFTL(RXFIFTL),
 .clear_fifo(TXCLR)
 );
 
  rx_fifo receivr_fifo(
 .clk(clk),
 .rst(rst),
 .data_in(rx_msg),
 .wr_en(rx_complete),
 .rd_en(rd_en),
 .data_out(data_out),
 .DR(DR),
 .FIFOEN(FIFOEN),
 .RXFIFTL(RXFIFTL),
 .clear_fifo(RXCLR),
 .OE(OE),
 .Char_tout(Char_tout)
 );
 
endmodule