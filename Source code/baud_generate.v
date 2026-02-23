module baud_generate(
	input clk,
	input rst_n,
	input [1:0]rx_baud,
	input [1:0]tx_baud,
	input tx_active,
	input rx_active,
	output reg rx_tick,
	output reg tx_tick);
	
	reg [13:0] rx_baud_tick,tx_baud_tick;
	reg[13:0] cnt_rx_tick;
	reg [13:0] cnt_tx_tick;
	always@(rx_baud) begin     // tinh thoi gian cua 1 tick
		case(rx_baud)                          //clk=50MHZ
			0:rx_baud_tick=651;						//fclk/(4800*16)
			1:rx_baud_tick=325;						//fclk/(9600*16)
			2:rx_baud_tick=163;						//fclk/(19200*16)
			3:rx_baud_tick=54;						//fclk/(57600*16)
			default: rx_baud_tick=54;
		endcase
	end
	always @(tx_baud) begin
		case(tx_baud)                          //clk=50MHZ
			0:tx_baud_tick=10416;						//fclk/(4800*16)
			1:tx_baud_tick=5208;						//fclk/(9600*16)
			2:tx_baud_tick=2604;						//fclk/(19200*16)
			3:tx_baud_tick=868;						//fclk/(57600*16)
			default: tx_baud_tick=868;
		endcase
	end
	always @(posedge clk or negedge rst_n) begin
		if(~rst_n) begin 
			rx_tick<=0;
			cnt_rx_tick<=0;
		end
		else begin
			if(rx_active) begin
				if(cnt_rx_tick==rx_baud_tick-1) begin
					cnt_rx_tick<=0;
					rx_tick<=1;
				end
				else begin
					cnt_rx_tick<= cnt_rx_tick+1;
					rx_tick<=0;
				end
			end
			else begin
				rx_tick<=0;
				cnt_rx_tick<=0;
			end
		end
	end
	
	always @(posedge clk or negedge rst_n)begin
		if(~rst_n)begin
			tx_tick<=0;
			cnt_tx_tick<=0;
		end
		else begin
			if(tx_active) begin
				if(cnt_tx_tick==tx_baud_tick-1) begin
					cnt_tx_tick<=0;
					tx_tick<=1;
				end
				else begin
					cnt_tx_tick<=cnt_tx_tick+1;
					tx_tick<=0;
				end
			end
			else begin
				tx_tick<=0;
				cnt_tx_tick<=0;
			end
		end
	end
endmodule