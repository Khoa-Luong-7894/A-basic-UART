module uart(
	input clk,
	input rst_n,
	input tx_ena_parity,
	input tx_mode_parity,
	input tx_start,
	input [7:0]tx_data_in,
	input cts_n,
	
	input [1:0]rx_baud,
	input [1:0]tx_baud,
	
	input read_rx_fifo,
	input write_tx_fifo,
	
	input rx_ena_parity,
	input rx_mode_parity,
	input rx_data_in,
	
	output tx_active,
	output tx_data_out,
	output tx_done,
	
	output frame_error,
	output rx_active,
	output rts_n,
	output rx_done,
	output rx_parity_error,
	output [7:0]rx_data_out);
	
		wire tx_tick,rx_tick;
		baud_generate u1(
			.clk(clk),
			.rst_n(rst_n),
			.rx_baud(rx_baud),
			.tx_baud(tx_baud),
			.tx_active(tx_active),
			.rx_active(rx_active),
			.tx_tick(tx_tick),
			.rx_tick(rx_tick));
			
		wire rx_fifo_full;
		wire [7:0]data_rx_fifo;
		fifo #(.WIDTH(8), .ADDR(4))rx_fifo(
			.clk(clk),
			.rst_n(rst_n),
			.wr(rx_done),
			.rd(read_rx_fifo),
			.wr_data(data_rx_fifo),
			.rd_data(rx_data_out),
			.full(rx_fifo_full),
			.empty());
		
			
		rx_luon u2(
			.clk(clk),
			.rst_n(rst_n),
			.rx_tick(rx_tick),
			.rx_ena_parity(rx_ena_parity),
			.rx_mode_parity(rx_mode_parity),
			.rx_data_in(rx_data_in),
			.rx_done(rx_done),
			.rx_parity_error(rx_parity_error),
			.rx_data_out(data_rx_fifo),
			.rts_n(rts_n),
			.rx_fifo_full(rx_fifo_full),
			.rx_active(rx_active),
			.frame_error(frame_error));
	
		wire tx_fifo_empty;
		wire read_tx_fifo;
		wire [7:0]tx_data_fifo;
		fifo #(.WIDTH(8), .ADDR(4))tx_fifo(
			.clk(clk),
			.rst_n(rst_n),
			.wr(write_tx_fifo),
			.rd(read_tx_fifo),
			.wr_data(tx_data_in),
			.rd_data(tx_data_fifo),
			.empty(tx_fifo_empty),
			.full()  );
			
		tx_luon u3(
			.clk(clk),
			.rst_n(rst_n),
			.tx_ena_parity(tx_ena_parity),
			.tx_mode_parity(tx_mode_parity),
			.tx_start(tx_start),
			.tx_tick(tx_tick),
			.cts_n(cts_n),
			.read_tx_fifo(read_tx_fifo),
			.tx_fifo_empty(tx_fifo_empty),
			.tx_data_in(tx_data_fifo),
			.tx_active(tx_active),
			.tx_data_out(tx_data_out),
			.tx_done(tx_done));	
endmodule