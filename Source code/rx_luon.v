module rx_luon(
	input clk,
	input rst_n,
	input rx_tick,
	input rx_ena_parity,
	input rx_mode_parity,
	input rx_data_in,
	input rx_fifo_full,
	
	output reg rx_done,
	output rts_n,
	output reg rx_parity_error,
	output reg rx_active,
	output reg [7:0] rx_data_out,
	output reg frame_error);
	
		localparam [2:0] IDLE=000,START=001,DATA=010,PARITY=011,STOP=100;
		localparam odd=1,even=0;
		reg parity_bit;
		reg [4:0] cnt_rx_tick;     // dem rx_tick
		reg [2:0] cnt_data;
		reg [2:0] STATE;
		
		reg rx_sync_0,rx_sync_1;
		wire start_detec;
		
		always @(posedge clk or negedge rst_n) begin	
			if(~rst_n) begin
				rx_sync_0 <= 1;
				rx_sync_1 <= 1;
			end
			else begin 
				rx_sync_0 <= rx_data_in;
				rx_sync_1 <= rx_sync_0;
			end
		end
		
		assign start_detec=(rx_sync_0==0)&&(rx_sync_1==1)&&(STATE==IDLE);
		always @(posedge clk or negedge rst_n) begin
			if(~rst_n) begin
				STATE<=IDLE;
				cnt_data<=0;
				cnt_rx_tick<=0;
				rx_done<=0;
				rx_parity_error<=0;
				rx_data_out<=0;
			end
			else begin
				case(STATE)
				IDLE:
				begin
					rx_done<=0;
					rx_parity_error<=0;
					rx_active<=0;
					cnt_data<=0;
					cnt_rx_tick<=0;
					frame_error<=0;
					if(start_detec==1 && rx_fifo_full==0) begin					
								STATE<=START;														
					end
					else STATE<=IDLE;
				end
				START:
				begin
					rx_active<=1;
					rx_done<=0;
					rx_parity_error<=0;
					if(rx_tick) begin
						if(cnt_rx_tick==7) begin
							if(rx_sync_1==0) begin	
								STATE<=DATA;
								cnt_rx_tick<=0;
							end
							else begin
								STATE<= IDLE;
							end					
						end
						else begin 
									cnt_rx_tick<=cnt_rx_tick+1;
									STATE<=START;
							  end
					end else begin
						STATE<=START;
					end
				end
				DATA:
				begin
					if(rx_tick) begin
						if(cnt_rx_tick==15) begin
							rx_data_out<={rx_sync_1,rx_data_out[7:1]};
							cnt_rx_tick<=0;
							if(cnt_data==7) begin
								STATE<=PARITY;
								cnt_data<=0;
							end
							else cnt_data<=cnt_data+1;
						end
						else cnt_rx_tick<=cnt_rx_tick+1;
					end else STATE<=DATA;
				end
				PARITY:
				begin
					if(~rx_ena_parity) begin
						cnt_rx_tick<=0;
						STATE<=STOP;
					end
					else begin
						if(rx_mode_parity==even) parity_bit<= ^rx_data_out;
						else parity_bit<= ~(^rx_data_out);
						if(rx_tick) begin
							if(cnt_rx_tick==15) begin
								cnt_rx_tick<=0;
								rx_parity_error<=(parity_bit==rx_sync_1)?0:1;
								STATE<=STOP;
							end
							else cnt_rx_tick<=cnt_rx_tick+1;
						end else STATE<= PARITY;						
					end					
				end
				STOP:
				begin
					if(rx_tick) begin
						if(cnt_rx_tick==15)begin
							if(rx_sync_1==1) begin
							   STATE<=IDLE;
								rx_done<=1;
								rx_active<=0;
							end
							else begin
								STATE<=IDLE;
								rx_done<=0;
								rx_active<=0;
								frame_error<=1;
							end
						end
						else cnt_rx_tick<=cnt_rx_tick+1;
					end
					else STATE <=STOP;
				end
				default: STATE<=IDLE;
				endcase
			end
		end
		assign rts_n=rx_fifo_full|| (~rst_n);
endmodule











