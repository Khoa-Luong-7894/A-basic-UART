module wrapper(
	input CLOCK_50,
	input [3:0]KEY,
	input [9:0]SW,
	output [9:0]LEDR,
	output [7:0]LEDG);
	
			wire tx_data_out;
		uart dut (
				.clk(CLOCK_50),
				.rst_n(KEY[1]),
				.tx_ena_parity(0),
				.tx_mode_parity(0),
				.tx_start(~KEY[2]),
				.tx_data_in(SW[7:0]),
				.cts_n(SW[9]),
				.rx_baud(2'b01),
				.tx_baud(2'b01),
				.read_rx_fifo(1),
				.write_tx_fifo(1),
				.rx_ena_parity(0),
				.rx_mode_parity(0),
				.rx_data_in(tx_data_out),
				.tx_active(tx_active),
				.tx_data_out(tx_data_out),
				.tx_done(),
				.rx_active(rx_active),
				.rts_n(LEDG[4]),
				.rx_done(),
				.rx_parity_error(LEDG[6]),
				.rx_data_out(LEDR[7:0]));
		
endmodule