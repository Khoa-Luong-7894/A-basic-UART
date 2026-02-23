module tx_luon (
  input clk,
  input rst_n,
  input tx_ena_parity,
  input tx_mode_parity,
  input tx_start,
  input [7:0] tx_data_in,
  input tx_fifo_empty,
  input cts_n,
  input tx_tick,
  output read_tx_fifo,
  output reg tx_active,
  output reg tx_data_out,	
  output reg tx_done);
  
		localparam [2:0] IDLE=000, START=001,DATA=010, STOP=011, PARITY=100;
		localparam even=0,odd=1;     // chọn tx_mode_parity
		reg [2:0] STATE;  // trang thai hien tai
		reg [2:0] cnt_data;   //dem bit data dang truyen
		reg [7:0] data_reg;   // luu gia tri tx_data_in
		reg parity_check;
		
	
		always @(posedge clk or negedge rst_n) begin
			if(~rst_n) begin
				 // ========== RESET T?T C? ==========
        STATE <= IDLE;
        tx_active <= 0;
        tx_data_out <= 1;    // Line v? m?c idle
        tx_done <= 0;
        cnt_data <= 0;
        data_reg <= 0;
        parity_check <= 0;
        // ==================================
			end
			else begin
				case(STATE)
				IDLE: 
				begin
						tx_active<=0;
						tx_data_out<=1;
						tx_done<=0;
						cnt_data<=0;
						if(tx_start && !tx_fifo_empty && !cts_n) begin
							STATE<=START;
							tx_active<=1;
						end
						else STATE<=IDLE;
				end
				START:
				begin	
						data_reg<=tx_data_in;
						tx_data_out<=0;
						tx_done<=0;
						tx_active<=1;
						if(tx_mode_parity==even) parity_check<=^data_reg;
						else parity_check <= ~(^data_reg);
											
						if(tx_tick) begin
							STATE<=DATA;
						end
						else begin
							STATE<=START;
						end		
				end
				DATA:
				begin
						tx_active<=1;
						tx_done<=0;
						tx_data_out<=data_reg[cnt_data];
						if(tx_tick) begin
							if(cnt_data==7)begin
								STATE<=PARITY;
								cnt_data<=0;
							end
							else begin
								cnt_data<=cnt_data+1;
								STATE<=DATA;
							end
						end
				end
				PARITY:
				begin
						tx_active<=1;
						tx_done<=0;
						if(tx_ena_parity) begin
							tx_data_out<=parity_check;
							if(tx_tick) begin
								STATE<=STOP;
							end
							else begin
								STATE<=PARITY;	
							end
						end
						else begin
							tx_data_out<=1;
							STATE<=STOP;
						end
				end
				STOP:
				begin
						tx_data_out<=1;
						if(tx_tick) begin
							tx_active<=1;
							tx_done<=1;
							STATE<=IDLE;
						end
						else begin
							STATE<= STOP;
						end
				end
				default: STATE<=IDLE;
				endcase
			end
		end
		assign read_tx_fifo=(tx_start && !tx_fifo_empty && !cts_n);
endmodule
















