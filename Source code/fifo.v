module fifo #(parameter WIDTH=8,ADDR=4)(
  input clk,
  input rst_n,
  input wr,
  input rd,
  input [WIDTH-1:0] wr_data,
  output reg [WIDTH-1:0] rd_data,
  output  full,empty
  );
	reg [ADDR-1:0] ptr_wr,ptr_rd;
	reg [WIDTH-1:0] mem_fifo [2**ADDR-1:0];
	reg [ADDR:0] cnt;
	
	always @(posedge clk) begin      //read
		if(!rst_n) begin 
			ptr_rd<=0;
		end
		else begin
			if(!empty && rd) begin
				rd_data<=mem_fifo[ptr_rd];
				ptr_rd<=ptr_rd+1;
			end
		end
	end
	
	always @(posedge clk) begin    //write
		if(!rst_n)  
			ptr_wr<=0;
		else begin
			if(!full && wr) begin
				mem_fifo[ptr_wr]<=wr_data;
				ptr_wr<=ptr_wr+1;
			end
		end
	end
	
	always @(posedge clk) begin
		if(!rst_n) cnt<=0;
		else begin
			case({rd,wr})
				2'b10:  cnt<=(empty)?cnt:cnt-1;
				2'b01:  cnt<=(full)?cnt:cnt+1;
				2'b11: begin
					if(empty) cnt<=cnt+1;
					else  if(full) cnt<=cnt-1;
							else cnt<=cnt;
				end
				default: cnt<=cnt;
			endcase
		end
	end
	
	assign empty =(cnt==0);
	assign full=(cnt==2**ADDR);
endmodule