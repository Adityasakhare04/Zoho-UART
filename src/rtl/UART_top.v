/* 

uart baud rate 115200,

as mentioned in datasheet it is universal keystone architecture ,
which uses cpu integration with 32 bit data bus,
before using this make sure to assert speceific internal registers data values as given in tb 
to get the expected output without internal registers data module may not work,
**must need the internal registers data **

Top level module which consists three sub modules ,
demux1_8,uart & registers.
*/

module UART_top(
clk,rst,tx_start,
tx,
rx,
wr_en,st_en,rd_en,
data_bus,sel,
data_in,data_out
);

input wire clk,rst;
input wire tx_start;
input wire rx;
input wire wr_en,st_en,rd_en;  // read ,write,store signals
input wire [2:0]sel;
input wire [31:0]data_bus;
input wire [7:0]data_in;


output wire tx;
output wire [7:0]data_out;

wire [31:0]DLL,DLH;
wire [31:0]mdr_data;
wire [31:0]mcr_data;
wire [31:0]ier_data;
wire [31:0]fcr_data;
wire [31:0]lcr_data; 
wire [31:0]pwr;

wire UTRST,URRST;
wire bclk_tick; 
wire LOOP;
wire OSM_SEL;
wire parity_error;
wire framing_error;
wire thr_empty;
wire thre;
wire temt;
wire [1:0]FIFOEN;
wire [1:0]RXFIFTL;
wire TXCLR,RXCLR;
wire DR;
wire RTS;
wire BC;
wire EPS;
wire PEN;
wire [1:0]WLS;
wire rx_complete;
wire STB;
wire FREE;
wire OE,BI,Char_tout;

/*demux takes a single 32 bit bus data and assign to
8 different internal registers based on select line*/

demux1_8 mux(
.data_bus(data_bus),
.sel(sel),
.bus1(DLL),
.bus2(DLH),
.bus3(mdr_data),
.bus4(mcr_data),
.bus5(ier_data),
.bus6(fcr_data),
.bus7(lcr_data),
.bus8(pwr)
);

/* uart module contains Tx,Rx,Tx fifo,Rx Fifo*/

uart UART(
.clk(clk),
.rst(rst),
.UTRST(UTRST),
.tx_start(tx_start),
.bclk_tick(bclk_tick),
.EPS(EPS),
.tx(tx),
.LOOP(LOOP),
.osm_sel(OSM_SEL),
.rx_ip(rx),
.URRST(URRST),
.parity_error(parity_error),
.framing_error(framing_error),
.wr_en(wr_en),
.st_en(st_en),
.data_in(data_in),
.thr_empty(thr_empty),
.thre(thre),
.temt(temt),
.FIFOEN(FIFOEN),
.RXFIFTL(RXFIFTL),
.TXCLR(TXCLR),
.rd_en(rd_en),
.DR(DR),
.RXCLR(RXCLR),
.RTS(RTS),
.BC(BC),
.PEN(PEN),
.STB(STB),
.WLS(WLS),
.FREE(FREE),
.data_out(data_out),
.rx_complete(rx_complete),
.OE(OE),
.BI(BI),
.Char_tout(Char_tout)
);

/* register module contains all internal registers
used by uart*/

registers REG(
.clk(clk),
.rst(rst),
.DLL(DLL),
.DLH(DLH),
.bclk_tick(bclk_tick),
.osm_sel(mdr_data),
.OSM_SEL(OSM_SEL),
.data_in(data_in),
.DR_INPUT(DR),
.parity_error(parity_error),
.framing_error(framing_error),
.thr_empty(thre),
.tx_empty(temt),
.mcr_data(mcr_data),
.LOOP(LOOP),
.ier_data(ier_data),
.FIFOEN(FIFOEN),
.fcr_data(fcr_data),
.RXFIFTL(RXFIFTL),
.TXCLR(TXCLR),
.RXCLR(RXCLR),
.UTRST(UTRST),
.URRST(URRST),
.RTS(RTS),
.lcr_data(lcr_data),
.BC(BC),
.EPS(EPS),
.PEN(PEN),
.STB(STB),
.WLS(WLS),
.pwr(pwr),
.FREE(FREE),
.overrun_error(OE),
.break_interrupt(BI),
.char_timeout(Char_tout)
);

endmodule