`timescale 1ns/1ps
module tb_rx_uart;
	reg clk,rst_n,tx_ena_parity,tx_mode_parity,tx_start,cts_n,rx_ena_parity,rx_mode_parity,
	rx_data_in,read_rx_fifo,write_tx_fifo;
	reg [7:0]tx_data_in;
	reg [1:0]rx_baud,tx_baud;
	wire tx_active,tx_data_out,tx_done,rx_active,rts_n,rx_done,rx_parity_error,frame_error;
	wire [7:0] rx_data_out;
	localparam even=0,odd=1; 
	
	uart dut (
		.clk(clk),
		.rst_n(rst_n),
		.tx_ena_parity(tx_ena_parity),
		.tx_mode_parity(tx_mode_parity),
		.tx_start(tx_start),
		.tx_data_in(tx_data_in),
		.cts_n(cts_n),
		.rx_baud(rx_baud),
		.tx_baud(tx_baud),
		.read_rx_fifo(read_rx_fifo),
		.write_tx_fifo(write_tx_fifo),
		.rx_ena_parity(rx_ena_parity),
		.rx_mode_parity(rx_mode_parity),
		.rx_data_in(rx_data_in),
		.tx_active(tx_active),
		.tx_data_out(tx_data_out),
		.tx_done(tx_done),
		.rx_active(rx_active),
		.rts_n(rts_n),
		.rx_done(rx_done),
		.rx_parity_error(rx_parity_error),
		.rx_data_out(rx_data_out),
		.frame_error(frame_error));
		
			
			
		
// tạo xung clock
	initial begin
		clk=0;
		forever #10 clk=~clk;       //clk=50MHZ => Tclk=20ns
	end 
	localparam PERIOD=20;
	
// reset module 
	task automatic reset();
		begin 
			rst_n = 0;
			#(5*PERIOD);
			rst_n = 1;
		end
	endtask
	
	
// tạo clock lệch không đồng bộ
	reg clkk;
	
	initial begin
		clkk=0;
		forever #20 clkk=~clkk;       //clk=25MHZ => Tclk=40ns
	end 
	localparam PERIODK=20;
	

	
	
// tạo baud_cycle để kiểm tra độc lập với tick	
	integer tx_baud_cycle;
	always @(rx_baud) begin
		case (rx_baud)
            0: tx_baud_cycle = 5208;
            1: tx_baud_cycle = 2604;
            2: tx_baud_cycle = 1302;
            3: tx_baud_cycle = 434;
      endcase
	end
	
	
	
// tạo đầu vào cho rx
	task send_rx_data_in;
		input [7:0]data_send;
		input rx_ena_parity_send;
		input rx_mode_parity_send;
		
		reg expected_parity;
		reg [10:0] frame;
		integer leng_frame;
		
		integer j;
		begin
			rx_data_in=1;    //gửi bất đồng bộ 
			#($urandom_range(500,1000));
			
			if(rx_ena_parity_send) begin
				if(rx_mode_parity_send==even) expected_parity=^data_send;
				else expected_parity=~(^data_send);
			end
			
			frame[0]=0;
			frame[8:1]=data_send;
			
			if(rx_ena_parity_send) begin
				frame[9]=expected_parity;
				frame[10]=1;
				leng_frame=11;
			end
			else begin
				frame[9]=1;
				leng_frame=10;
			end
			
			for(j=0;j<leng_frame;j=j+1) begin
				rx_data_in=frame[j];
				repeat ($urandom_range(tx_baud_cycle-tx_baud_cycle/10,tx_baud_cycle+tx_baud_cycle/10)) @(posedge clkk);
			end
		end
	endtask
	
	
// TẠO NHIỄU GIẢ TRÊN ĐƯỜNG TRUYỀN 
	task automatic noise();
		rx_data_in=1;
		#100 rx_data_in=0;
		#(10*PERIOD) rx_data_in=1;
		#(tx_baud_cycle*PERIOD);
	endtask
	
	
//Tạo khung truyền sai stop bit bằng 0	
	task send_rx_data_in_error;
		input [7:0]data_send;
		input rx_ena_parity_send;
		input rx_mode_parity_send;
		
		reg expected_parity;
		reg [10:0] frame;
		integer leng_frame;
		
		integer j;
		begin
			rx_data_in=1;    //idle trước start
			#($urandom_range(500,1000));
			
			if(rx_ena_parity_send) begin
				if(rx_mode_parity_send==even) expected_parity=^data_send;
				else expected_parity=~(^data_send);
			end
			
			frame[0]=0;
			frame[8:1]=data_send;
			
			if(rx_ena_parity_send) begin
				frame[9]=expected_parity;
				frame[10]=0;
				leng_frame=11;
			end
			else begin
				frame[9]=0;
				leng_frame=10;
			end
			
			for(j=0;j<leng_frame;j=j+1) begin
				rx_data_in=frame[j];
				repeat (tx_baud_cycle) @(posedge clkk);
			end
		end
	endtask
	
	
	
		
	reg error;
	reg[7:0] random_rx_data_in;
	integer i;
	initial begin
		reset();
		
		// thiết lập giá trị đầu
		rx_ena_parity=0;
		rx_mode_parity=even;
		rx_baud=0;
		read_rx_fifo=1;
		
		
		//kiểm tra khi reset=0 tín hiệu rts_n=1
		$display(" KIEM TRA TIN HIEU BAT TAY RTS_N KHI RESET=0 ");		
		rst_n=0;
		#(1000);
		if(rts_n==1) $display("PASS!!! , rts_n=%b  ,  rst_n=%b ",rts_n,rst_n);
		else begin
			$display("FAIL!!! ,  rts_n=%b  , rst_n=%b "  ,rts_n,rst_n);
			$stop;
		end
		
		// kiểm tra khi rx_fifo đầy tín hiệu rts_n=1
		$display(" \n KIEM TRA TIN HIEU BAT TAY RTS_N KHI RX_FIFO DAY ");
		reset();
		read_rx_fifo=0;
		for(i=0;i<=20;i=i+1) begin
			random_rx_data_in=$urandom_range(0,255);
			send_rx_data_in(random_rx_data_in,rx_ena_parity,rx_mode_parity);
		end
		if(rts_n==1) $display("PASS!!! , rts_n=%b  , rx_fifo_full=%b  , so phan tu rx_fifo=%d  ",
										rts_n,dut.rx_fifo.full, dut.rx_fifo.cnt);
		else $display("FAIL!!! , rts_n=%b  , rx_fifo_full=%b  , so phan tu rx_fifo=%d  ",
										rts_n,dut.rx_fifo.full, dut.rx_fifo.cnt);
		
		//kiểm tra nhiễu khi đang idle rx xuống 0 trong vài chu kì

		$display("\n KIEM TRA NHIEU DUONG TRUYEN KHI DANG IDLE RX XUONG 0 TRONG VAI CHU KI ");
		reset();
		noise();
		if(rx_active==0) $display("PASS!!! , rx_active=%b", rx_active);
		else $display("FAIL!!! , rx_active=%b", rx_active);
		
		
		//Kiểm tra sai khung truyền , stop bit bằng 0
		$display("\n KIEM TRA SAI KHUNG TRUYEN STOP BIT BANG 0 ");
		reset();
		random_rx_data_in=$urandom_range(0,255);
		error=0;
			       fork 
								begin
									send_rx_data_in_error(random_rx_data_in,rx_ena_parity,rx_mode_parity);	
								end
								
								begin
									@(posedge frame_error);	
									error=1;
								end							
					 join
		if(error==1) 
			$display("PASS!!! , frame_error=%b", error);
		else $display("FAIL!!! , frame_error=%b", error);

		
		
		//Kiểm tra các chế độ parity bit, dữ liệu ngẫu nhiên với baud bằng 4800
		$display(" \n KIEM TRA UART RXD rx_baud=4800 rx_ena_parity=0 RANDOM 10 VECTORS ");
		rx_baud=0;
		rx_ena_parity=0;
		read_rx_fifo=1;
		for(i=0;i<10;i=i+1) begin				
						random_rx_data_in=$urandom_range(0,255);					
						$display("\n TEST %d: rx_data_in=%b,rx_ena_parity=%b, rx_mode_parity=%s",
						i,random_rx_data_in,rx_ena_parity,
						(~rx_ena_parity)?"KHONG CO":(rx_mode_parity)?"ODD":"EVEN");		
						fork 
								begin
									send_rx_data_in(random_rx_data_in,rx_ena_parity,rx_mode_parity);		
								end
								
								begin
									@(posedge rx_done);	
									@(negedge rx_done);
									# (2*PERIOD);
									if(rx_data_out!==random_rx_data_in) begin
										$display("FAIL!!! : rx_data_out=%b, expected=%b ",rx_data_out, random_rx_data_in);
										$stop;
									end
									else
									begin
										if(rx_parity_error!==0) begin
											$display("FAIL!!!: parity error detected");
											$stop;
										end
										else begin
											 $display("PASS!!!");
										end						
									end
								end							
					 join;																
		 end
		
		$display(" \n KIEM TRA UART RXD rx_baud=4800 rx_ena_parity=1 rx_mode_parity=even RANDOM 10 VECTORS ");
		rx_ena_parity=1;
		rx_mode_parity=even;
		for(i=0;i<10;i=i+1) begin				
						random_rx_data_in=$urandom_range(0,255);					
						$display("\n TEST %d: rx_data_in=%b,rx_ena_parity=%b, rx_mode_parity=%s",
						i,random_rx_data_in,rx_ena_parity,
						(~rx_ena_parity)?"KHONG CO":(rx_mode_parity)?"ODD":"EVEN");		
						fork 
								begin
									send_rx_data_in(random_rx_data_in,rx_ena_parity,rx_mode_parity);		
								end
								
								begin
									@(posedge rx_done);	
									@(negedge rx_done);
									# (2*PERIOD);
									if(rx_data_out!==random_rx_data_in) begin
										$display("FAIL!!! : rx_data_out=%b, expected=%b ",rx_data_out, random_rx_data_in);
										$stop;
									end
									else
									begin
										if(rx_parity_error!==0) begin
											$display("FAIL!!!: parity error detected");
											$stop;
										end
										else begin
											 $display("PASS!!!");
										end						
									end
								end							
					 join;																
		 end
		 
		 $display(" \n KIEM TRA UART RXD rx_baud=4800 rx_ena_parity=1 rx_mode_parity=odd RANDOM 10 VECTORS ");
		 rx_mode_parity=odd;
		for(i=0;i<10;i=i+1) begin				
						random_rx_data_in=$urandom_range(0,255);					
						$display("\n TEST %d: rx_data_in=%b,rx_ena_parity=%b, rx_mode_parity=%s",
						i,random_rx_data_in,rx_ena_parity,
						(~rx_ena_parity)?"KHONG CO":(rx_mode_parity)?"ODD":"EVEN");		
						fork 
								begin
									send_rx_data_in(random_rx_data_in,rx_ena_parity,rx_mode_parity);		
								end
								
								begin
									@(posedge rx_done);	
									@(negedge rx_done);
									# (2*PERIOD);
									if(rx_data_out!==random_rx_data_in) begin
										$display("FAIL!!! : rx_data_out=%b, expected=%b ",rx_data_out, random_rx_data_in);
										$stop;
									end
									else
									begin
										if(rx_parity_error!==0) begin
											$display("FAIL!!!: parity error detected");
											$stop;
										end
										else begin
											 $display("PASS!!!");
										end						
									end
								end							
					 join;																
		 end
		 
		 //Kiểm tra các chế độ parity bit, dữ liệu ngẫu nhiên với baud bằng 9600
		 rx_baud=1;
		rx_ena_parity=0;
		read_rx_fifo=1;
		$display(" \n KIEM TRA UART RXD rx_baud=9600 rx_ena_parity=0 RANDOM 10 VECTORS ");
		for(i=0;i<10;i=i+1) begin				
						random_rx_data_in=$urandom_range(0,255);					
						$display("\n TEST %d: rx_data_in=%b,rx_ena_parity=%b, rx_mode_parity=%s",
						i,random_rx_data_in,rx_ena_parity,
						(~rx_ena_parity)?"KHONG CO":(rx_mode_parity)?"ODD":"EVEN");		
						fork 
								begin
									send_rx_data_in(random_rx_data_in,rx_ena_parity,rx_mode_parity);		
								end
								
								begin
									@(posedge rx_done);	
									@(negedge rx_done);
									# (2*PERIOD);
									if(rx_data_out!==random_rx_data_in) begin
										$display("FAIL!!! : rx_data_out=%b, expected=%b ",rx_data_out, random_rx_data_in);
										$stop;
									end
									else
									begin
										if(rx_parity_error!==0) begin
											$display("FAIL!!!: parity error detected");
											$stop;
										end
										else begin
											 $display("PASS!!!");
										end						
									end
								end							
					 join;																
		 end
		
		$display(" \n KIEM TRA UART RXD rx_baud=9600 rx_ena_parity=1 rx_mode_parity=even RANDOM 10 VECTORS ");
		rx_ena_parity=1;
		rx_mode_parity=even;
		for(i=0;i<10;i=i+1) begin				
						random_rx_data_in=$urandom_range(0,255);					
						$display("\n TEST %d: rx_data_in=%b,rx_ena_parity=%b, rx_mode_parity=%s",
						i,random_rx_data_in,rx_ena_parity,
						(~rx_ena_parity)?"KHONG CO":(rx_mode_parity)?"ODD":"EVEN");		
						fork 
								begin
									send_rx_data_in(random_rx_data_in,rx_ena_parity,rx_mode_parity);		
								end
								
								begin
									@(posedge rx_done);	
									@(negedge rx_done);
									# (2*PERIOD);
									if(rx_data_out!==random_rx_data_in) begin
										$display("FAIL!!! : rx_data_out=%b, expected=%b ",rx_data_out, random_rx_data_in);
										$stop;
									end
									else
									begin
										if(rx_parity_error!==0) begin
											$display("FAIL!!!: parity error detected");
											$stop;
										end
										else begin
											 $display("PASS!!!");
										end						
									end
								end							
					 join;																
		 end
		 
		 $display(" \n KIEM TRA UART RXD rx_baud=9600 rx_ena_parity=1 rx_mode_parity=odd RANDOM 10 VECTORS ");
		 rx_mode_parity=odd;
		for(i=0;i<10;i=i+1) begin				
						random_rx_data_in=$urandom_range(0,255);					
						$display("\n TEST %d: rx_data_in=%b,rx_ena_parity=%b, rx_mode_parity=%s",
						i,random_rx_data_in,rx_ena_parity,
						(~rx_ena_parity)?"KHONG CO":(rx_mode_parity)?"ODD":"EVEN");		
						fork 
								begin
									send_rx_data_in(random_rx_data_in,rx_ena_parity,rx_mode_parity);		
								end
								
								begin
									@(posedge rx_done);	
									@(negedge rx_done);
									# (2*PERIOD);
									if(rx_data_out!==random_rx_data_in) begin
										$display("FAIL!!! : rx_data_out=%b, expected=%b ",rx_data_out, random_rx_data_in);
										$stop;
									end
									else
									begin
										if(rx_parity_error!==0) begin
											$display("FAIL!!!: parity error detected");
											$stop;
										end
										else begin
											 $display("PASS!!!");
										end						
									end
								end							
					 join;																
		 end
		 
		 
		 //Kiểm tra các chế độ parity bit, dữ liệu ngẫu nhiên với baud bằng 19200
		 rx_baud=2;
		rx_ena_parity=0;
		read_rx_fifo=1;
		$display(" \n KIEM TRA UART RXD rx_baud=19200 rx_ena_parity=0 RANDOM 10 VECTORS ");
		for(i=0;i<10;i=i+1) begin				
						random_rx_data_in=$urandom_range(0,255);					
						$display("\n TEST %d: rx_data_in=%b,rx_ena_parity=%b, rx_mode_parity=%s",
						i,random_rx_data_in,rx_ena_parity,
						(~rx_ena_parity)?"KHONG CO":(rx_mode_parity)?"ODD":"EVEN");		
						fork 
								begin
									send_rx_data_in(random_rx_data_in,rx_ena_parity,rx_mode_parity);		
								end
								
								begin
									@(posedge rx_done);	
									@(negedge rx_done);
									# (2*PERIOD);
									if(rx_data_out!==random_rx_data_in) begin
										$display("FAIL!!! : rx_data_out=%b, expected=%b ",rx_data_out, random_rx_data_in);
										$stop;
									end
									else
									begin
										if(rx_parity_error!==0) begin
											$display("FAIL!!!: parity error detected");
											$stop;
										end
										else begin
											 $display("PASS!!!");
										end						
									end
								end							
					 join;																
		 end
		
		$display(" \n KIEM TRA UART RXD rx_baud=19200 rx_ena_parity=1 rx_mode_parity=even RANDOM 10 VECTORS ");
		rx_ena_parity=1;
		rx_mode_parity=even;
		for(i=0;i<10;i=i+1) begin				
						random_rx_data_in=$urandom_range(0,255);					
						$display("\n TEST %d: rx_data_in=%b,rx_ena_parity=%b, rx_mode_parity=%s",
						i,random_rx_data_in,rx_ena_parity,
						(~rx_ena_parity)?"KHONG CO":(rx_mode_parity)?"ODD":"EVEN");		
						fork 
								begin
									send_rx_data_in(random_rx_data_in,rx_ena_parity,rx_mode_parity);		
								end
								
								begin
									@(posedge rx_done);	
									@(negedge rx_done);
									# (2*PERIOD);
									if(rx_data_out!==random_rx_data_in) begin
										$display("FAIL!!! : rx_data_out=%b, expected=%b ",rx_data_out, random_rx_data_in);
										$stop;
									end
									else
									begin
										if(rx_parity_error!==0) begin
											$display("FAIL!!!: parity error detected");
											$stop;
										end
										else begin
											 $display("PASS!!!");
										end						
									end
								end							
					 join;																
		 end
		 
		 $display(" \n KIEM TRA UART RXD rx_baud=19200 rx_ena_parity=1 rx_mode_parity=odd RANDOM 10 VECTORS ");
		 rx_mode_parity=odd;
		for(i=0;i<10;i=i+1) begin				
						random_rx_data_in=$urandom_range(0,255);					
						$display("\n TEST %d: rx_data_in=%b,rx_ena_parity=%b, rx_mode_parity=%s",
						i,random_rx_data_in,rx_ena_parity,
						(~rx_ena_parity)?"KHONG CO":(rx_mode_parity)?"ODD":"EVEN");		
						fork 
								begin
									send_rx_data_in(random_rx_data_in,rx_ena_parity,rx_mode_parity);		
								end
								
								begin
									@(posedge rx_done);	
									@(negedge rx_done);
									# (2*PERIOD);
									if(rx_data_out!==random_rx_data_in) begin
										$display("FAIL!!! : rx_data_out=%b, expected=%b ",rx_data_out, random_rx_data_in);
										$stop;
									end
									else
									begin
										if(rx_parity_error!==0) begin
											$display("FAIL!!!: parity error detected");
											$stop;
										end
										else begin
											 $display("PASS!!!");
										end						
									end
								end							
					 join;																
		 end
		 
		 
		 	 //Kiểm tra các chế độ parity bit, dữ liệu ngẫu nhiên với baud bằng 57600
		 rx_baud=3;
		rx_ena_parity=0;
		read_rx_fifo=1;
		$display(" \n KIEM TRA UART RXD rx_baud=57600 rx_ena_parity=0 RANDOM 10 VECTORS ");
		for(i=0;i<10;i=i+1) begin				
						random_rx_data_in=$urandom_range(0,255);					
						$display("\n TEST %d: rx_data_in=%b,rx_ena_parity=%b, rx_mode_parity=%s",
						i,random_rx_data_in,rx_ena_parity,
						(~rx_ena_parity)?"KHONG CO":(rx_mode_parity)?"ODD":"EVEN");		
						fork 
								begin
									send_rx_data_in(random_rx_data_in,rx_ena_parity,rx_mode_parity);		
								end
								
								begin
									@(posedge rx_done);	
									@(negedge rx_done);
									# (2*PERIOD);
									if(rx_data_out!==random_rx_data_in) begin
										$display("FAIL!!! : rx_data_out=%b, expected=%b ",rx_data_out, random_rx_data_in);
										$stop;
									end
									else
									begin
										if(rx_parity_error!==0) begin
											$display("FAIL!!!: parity error detected");
											$stop;
										end
										else begin
											 $display("PASS!!!");
										end						
									end
								end							
					 join;																
		 end
		
		$display(" \n KIEM TRA UART RXD rx_baud=57600 rx_ena_parity=1 rx_mode_parity=even RANDOM 10 VECTORS ");
		rx_ena_parity=1;
		rx_mode_parity=even;
		for(i=0;i<10;i=i+1) begin				
						random_rx_data_in=$urandom_range(0,255);					
						$display("\n TEST %d: rx_data_in=%b,rx_ena_parity=%b, rx_mode_parity=%s",
						i,random_rx_data_in,rx_ena_parity,
						(~rx_ena_parity)?"KHONG CO":(rx_mode_parity)?"ODD":"EVEN");		
						fork 
								begin
									send_rx_data_in(random_rx_data_in,rx_ena_parity,rx_mode_parity);		
								end
								
								begin
									@(posedge rx_done);	
									@(negedge rx_done);
									# (2*PERIOD);
									if(rx_data_out!==random_rx_data_in) begin
										$display("FAIL!!! : rx_data_out=%b, expected=%b ",rx_data_out, random_rx_data_in);
										$stop;
									end
									else
									begin
										if(rx_parity_error!==0) begin
											$display("FAIL!!!: parity error detected");
											$stop;
										end
										else begin
											 $display("PASS!!!");
										end						
									end
								end							
					 join;																
		 end
		 
		 $display(" \n KIEM TRA UART RXD rx_baud=57600 rx_ena_parity=1 rx_mode_parity=odd RANDOM 10 VECTORS ");
		 rx_mode_parity=odd;
		for(i=0;i<10;i=i+1) begin				
						random_rx_data_in=$urandom_range(0,255);					
						$display("\n TEST %d: rx_data_in=%b,rx_ena_parity=%b, rx_mode_parity=%s",
						i,random_rx_data_in,rx_ena_parity,
						(~rx_ena_parity)?"KHONG CO":(rx_mode_parity)?"ODD":"EVEN");		
						fork 
								begin
									send_rx_data_in(random_rx_data_in,rx_ena_parity,rx_mode_parity);		
								end
								
								begin
									@(posedge rx_done);	
									@(negedge rx_done);
									# (2*PERIOD);
									if(rx_data_out!==random_rx_data_in) begin
										$display("FAIL!!! : rx_data_out=%b, expected=%b ",rx_data_out, random_rx_data_in);
										$stop;
									end
									else
									begin
										if(rx_parity_error!==0) begin
											$display("FAIL!!!: parity error detected");
											$stop;
										end
										else begin
											 $display("PASS!!!");
										end						
									end
								end							
					 join;																
		 end
		 
		 
	 $stop;		
	end
endmodule

