module tb_fifo;
	
	parameter WIDTH=8;
	parameter ADDR = 4;
	
	reg clk, rst_n;
	reg wr, rd;
	reg [WIDTH-1:0] wr_data;
	wire [WIDTH-1:0] rd_data;
	wire full, empty;
	
	fifo #(WIDTH, ADDR) dut (clk,rst_n,wr,rd,wr_data,rd_data,full,empty);
	
	initial begin
		clk=0;
		forever #10 clk=~clk;
	end
	
	task write_fifo(input[WIDTH-1:0] data); //ghi 1 phan tu
	begin
		@(posedge clk);
		wr=1; rd=0;
		wr_data = data;
		@(posedge clk);
		wr=0;
		$display("WRITE: wr_data=%0d | full=%0d empty=%0d", data, full, empty);
	end
	endtask
	
	task read_fifo;// doc 1 phan tu
	begin
		@(posedge clk);
		wr=0; rd=1;
		@(posedge clk);
		rd=0;
		$display("READ: rd_data=%0d | full=%0d empty=%0d", rd_data, full, empty);
	end
	endtask
	
	task read_write_fifo(input[WIDTH-1:0] data);
	begin
		@(posedge clk);
		wr=1; rd=1;
		wr_data = data;
		@(posedge clk);
		wr=0; rd=0;
		$display("READ_WRITE: wr_data=%0d | rd_data=%0d | full=%0d empty=%0d", data, rd_data, full, empty);
	end
	endtask
	
	integer i;
	initial begin
		wr=0; rd=0; wr_data=0;
		rst_n=0;
		@(posedge clk);
		rst_n=1;
		
		//test 1
		$display("\n===TEST 1: GHI 16 PHAN TU===\n");
		for(i=0;i<=15;i=i+1) begin
			write_fifo(i);
		end
		#20;
		if(full) $display("PASS: fifo full sau khi ghi 16 phan tu\n");
		else     $display("FAIL: fifo khong full sau khi ghi 16 phan tu\n");
		repeat(10) @(posedge clk);
		
		//test 2
		$display("\n===TEST 2: DOC 16 PHAN TU===\n");
		for(i=0;i<=15;i=i+1) begin
			read_fifo();
		end
		#20;
		if(empty) $display("PASS: fifo empty sau khi doc 16 phan tu\n");
		else     $display("FAIL: fifo khong empty sau khi doc 16 phan tu\n");
		repeat(10) @(posedge clk);
		
		//test 3
		$display("\n===TEST 3: VUA DOC + VUA GHI ===\n");
		
		$display("\n---Case 1: FIFO empty---");//chi ghi ko doc
		read_write_fifo(55); 
		repeat(5) @(posedge clk);
		
		$display("\n---Case 2: FIFO full---");//chi doc ko ghi
		for (i = 0; i < 15; i=i+1) write_fifo(i + 100);
		repeat(5) @(posedge clk);
		read_write_fifo(99);
		repeat(5) @(posedge clk);
		
		$display("\n---Case 3: FIFO BINH THUONG---");//vua doc, vua ghi
		read_write_fifo(200);
		repeat(5) @(posedge clk);
			
		$stop;
	end

endmodule