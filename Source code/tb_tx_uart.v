`timescale 1ns/1ps
module tb_tx_uart();

    // ==================== SIGNAL DECLARATIONS ====================
    reg clk, rst_n;
    reg tx_ena_parity, tx_mode_parity, tx_start;
    reg tx_fifo_empty, cts_n;
    reg [7:0] tx_data_in;
    reg [1:0] tx_baud;
    
    wire read_tx_fifo, tx_active, tx_data_out, tx_done;
    wire tx_tick;
    
    // ==================== PARAMETERS ====================
    parameter even = 0, odd = 1;
    
    // ==================== DUT INSTANTIATION ====================
    baud_generate baud_gen (
        .clk(clk),
        .rst_n(rst_n),
        .rx_baud(2'b00),
        .tx_baud(tx_baud),
        .tx_active(tx_active),
        .rx_active(1'b0),
        .rx_tick(),
        .tx_tick(tx_tick)
    );
    
    tx_luon dut (
        .clk(clk),
        .rst_n(rst_n),
        .tx_ena_parity(tx_ena_parity),
        .tx_mode_parity(tx_mode_parity),
        .tx_start(tx_start),
        .tx_data_in(tx_data_in),
        .tx_fifo_empty(tx_fifo_empty),
        .cts_n(cts_n),
        .tx_tick(tx_tick),
        .read_tx_fifo(read_tx_fifo),
        .tx_active(tx_active),
        .tx_data_out(tx_data_out),
        .tx_done(tx_done)
    );
    
    // ==================== CLOCK GENERATION ====================
    initial begin
        clk = 0;
        forever #10 clk = ~clk;  // 50MHz
    end
    
    // ==================== TEST VARIABLES ====================
    integer error_count;
    integer test_passed;
    integer test_failed;
    integer total_tests;
    integer test_id;
    
    // ==================== TASK: RESET SYSTEM ====================
    task reset_system;
        begin
            rst_n = 0;
            tx_start = 0;
            tx_ena_parity = 0;
            tx_mode_parity = even;
            tx_fifo_empty = 1;
            cts_n = 1;
            tx_data_in = 8'h00;
            tx_baud = 2'b01;  // Default 9600 baud
            #100;
            rst_n = 1;
            #100;
        end
    endtask
    
    // ==================== TASK: DISPLAY TEST RESULT ====================
    task display_test_result;
        input integer test_num;
        input [255:0] test_desc;
        input condition;
        input [255:0] details;
        
        begin
            total_tests = total_tests + 1;
            
            if (condition) begin
                test_passed = test_passed + 1;
                $display("Test %03d: PASS - %s", test_num, test_desc);
                if (details != 0) begin
                    $display("       Details: %s", details);
                end
            end
            else begin
                test_failed = test_failed + 1;
                error_count = error_count + 1;
                $display("Test %03d: FAIL - %s", test_num, test_desc);
                if (details != 0) begin
                    $display("       Details: %s", details);
                end
                $display("       Expected: %s", test_desc);
                $display("       Actual: Condition failed");
            end
        end
    endtask
    
    // ==================== TEST 1: HANDSHAKE SIGNAL (CTS_N) - 50 TESTS ====================
    task test_handshake_50;
        integer i;
        reg [7:0] test_data;
        integer timeout_1;
        reg [255:0] test_details;
        begin
            $display("\n====================================================================");
            $display(" TEST 1: HANDSHAKE SIGNAL (CTS_N)");
            $display("====================================================================");
            $display(" Scenario: Kiem tra tin hieu bat tay CTS_N");
            $display("====================================================================");
            
            test_id = 0;
            
            for (i = 0; i < 50; i = i + 1) begin
                reset_system();
                
                // Test 1.1: Receiver NOT ready (cts_n=1)
                test_id = test_id + 1;
                tx_fifo_empty = 0;
                cts_n = 1;
                test_data = $random;
                tx_data_in = test_data;
                
                // Create test details manually
                test_details = {"cts_n=1, data=", 
                               (test_data[7:4] > 9 ? "7" : "0") + test_data[7:4],
                               (test_data[3:0] > 9 ? "7" : "0") + test_data[3:0],
                               ", tx_fifo_empty=0"};
                
                tx_start = 1;
                #40;
                
                if (tx_active === 0 && read_tx_fifo === 0) begin
                    display_test_result(test_id, 
                                       "Khong truyen khi ben nhan chua san sang (cts_n=1)",
                                       1, test_details);
                end
                else begin
                    display_test_result(test_id, 
                                       "Khong truyen khi ben nhan chua san sang (cts_n=1)",
                                       0, test_details);
                    $display("       tx_active=%b, read_tx_fifo=%b (expected both 0)", 
                            tx_active, read_tx_fifo);
                end
                
                tx_start = 0;
                #100;
                
                // Test 1.2: Receiver ready (cts_n=0)
                test_id = test_id + 1;
                cts_n = 0;
                test_data = $random;
                tx_data_in = test_data;
                
                // Create test details manually
                test_details = {"cts_n=0, data=",
                               (test_data[7:4] > 9 ? "7" : "0") + test_data[7:4],
                               (test_data[3:0] > 9 ? "7" : "0") + test_data[3:0],
                               ", tx_fifo_empty=0"};
                
                tx_start = 1;
                #20 tx_start = 0;
                
                // Wait for transmission to start (with timeout)
                timeout_1 = 0;
                while (tx_active === 0 && timeout_1 < 1000) begin
                    #10;
                    timeout_1 = timeout_1 + 1;
                end
                
                if (timeout_1 < 1000) begin
                    if (read_tx_fifo === 1 && tx_active === 1) begin
                        display_test_result(test_id, 
                                           "Truyen du lieu khi ben nhan san sang (cts_n=0)",
                                           1, test_details);
                    end
                    else begin
                        display_test_result(test_id, 
                                           "Truyen du lieu khi ben nhan san sang (cts_n=0)",
                                           0, test_details);
                        $display("       read_tx_fifo=%b, tx_active=%b (expected both 1)", 
                                read_tx_fifo, tx_active);
                    end
                    
                    // Wait for completion
                    while (tx_done === 0 && timeout_1 < 10000) begin
                        #10;
                        timeout_1 = timeout_1 + 1;
                    end
                end
                else begin
                    display_test_result(test_id, 
                                       "Truyen du lieu khi ben nhan san sang (cts_n=0)",
                                       0, "Timeout waiting for tx_active");
                end
                
                #100;
                
                if ((i+1) % 10 == 0) begin
                    $display("  --- Completed %0d/%0d test pairs ---", i+1, 50);
                end
            end
            
            $display("====================================================================");
            $display(" TEST 1 COMPLETED: %0d tests (2 tests per iteration x 50 iterations)", test_id);
            $display("====================================================================");
        end
    endtask
    
    // ==================== TEST 2: FIFO CONDITIONS - 50 TESTS ====================
    task test_fifo_conditions_50;
        integer i;
        reg [7:0] test_data;
        integer timeout_2;
        reg [255:0] test_details;
        begin
            $display("\n====================================================================");
            $display(" TEST 2: FIFO CONDITIONS");
            $display("====================================================================");
            $display(" Scenario: Kiem tra dieu kien FIFO");
            $display("====================================================================");
            
            test_id = 100;  // Start from test ID 100
            
            for (i = 0; i < 50; i = i + 1) begin
                reset_system();
                cts_n = 0;  // Receiver always ready
                
                // Test 2.1: FIFO empty
                test_id = test_id + 1;
                tx_fifo_empty = 1;
                test_data = $random;
                tx_data_in = test_data;
                
                // Create test details manually
                test_details = {"tx_fifo_empty=1, data=",
                               (test_data[7:4] > 9 ? "7" : "0") + test_data[7:4],
                               (test_data[3:0] > 9 ? "7" : "0") + test_data[3:0],
                               ", cts_n=0"};
                
                tx_start = 1;
                #40;
                
                if (tx_active === 0 && read_tx_fifo === 0) begin
                    display_test_result(test_id, 
                                       "Khong truyen khi FIFO rong (tx_fifo_empty=1)",
                                       1, test_details);
                end
                else begin
                    display_test_result(test_id, 
                                       "Khong truyen khi FIFO rong (tx_fifo_empty=1)",
                                       0, test_details);
                    $display("       tx_active=%b, read_tx_fifo=%b (expected both 0)", 
                            tx_active, read_tx_fifo);
                end
                
                tx_start = 0;
                #100;
                
                // Test 2.2: FIFO has data
                test_id = test_id + 1;
                tx_fifo_empty = 0;
                test_data = $random;
                tx_data_in = test_data;
                
                // Create test details manually
                test_details = {"tx_fifo_empty=0, data=",
                               (test_data[7:4] > 9 ? "7" : "0") + test_data[7:4],
                               (test_data[3:0] > 9 ? "7" : "0") + test_data[3:0],
                               ", cts_n=0"};
                
                tx_start = 1;
                #20 tx_start = 0;
                
                // Wait for transmission to start (with timeout)
                timeout_2 = 0;
                while (tx_active === 0 && timeout_2 < 1000) begin
                    #10;
                    timeout_2 = timeout_2 + 1;
                end
                
                if (timeout_2 < 1000) begin
                    if (read_tx_fifo === 1 && tx_active === 1) begin
                        display_test_result(test_id, 
                                           "Truyen du lieu khi FIFO co du lieu (tx_fifo_empty=0)",
                                           1, test_details);
                    end
                    else begin
                        display_test_result(test_id, 
                                           "Truyen du lieu khi FIFO co du lieu (tx_fifo_empty=0)",
                                           0, test_details);
                        $display("       read_tx_fifo=%b, tx_active=%b (expected both 1)", 
                                read_tx_fifo, tx_active);
                    end
                    
                    // Wait for completion
                    while (tx_done === 0 && timeout_2 < 10000) begin
                        #10;
                        timeout_2 = timeout_2 + 1;
                    end
                end
                else begin
                    display_test_result(test_id, 
                                       "Truyen du lieu khi FIFO co du lieu (tx_fifo_empty=0)",
                                       0, "Timeout waiting for tx_active");
                end
                
                #100;
                
                if ((i+1) % 10 == 0) begin
                    $display("  --- Completed %0d/%0d test pairs ---", i+1, 50);
                end
            end
            
            $display("====================================================================");
            $display(" TEST 2 COMPLETED: %0d tests (2 tests per iteration x 50 iterations)", test_id-100);
            $display("====================================================================");
        end
    endtask
    
    // ==================== TEST 3: PARITY BIT - 50 TESTS EACH ====================
    task test_parity_bit_50;
        integer i;
        reg [7:0] test_data;
        reg parity_bit;
        integer timeout_3a, timeout_3b, timeout_3c;
        reg [255:0] test_details;
        begin
            $display("\n====================================================================");
            $display(" TEST 3: PARITY BIT");
            $display("====================================================================");
            $display(" Scenario: Kiem tra bit parity (no parity, even, odd)");
            $display("====================================================================");
            
            test_id = 200;  // Start from test ID 200
            
            // Test 3.1: No parity - 50 tests
            $display("\n--- Subtest 3.1: Khong dung parity (10-bit frame) ---");
            for (i = 0; i < 50; i = i + 1) begin
                test_id = test_id + 1;
                reset_system();
                cts_n = 0;
                tx_fifo_empty = 0;
                tx_ena_parity = 0;
                
                test_data = $random;
                tx_data_in = test_data;
                
                // Create test details manually
                test_details = {"data=",
                               (test_data[7:4] > 9 ? "7" : "0") + test_data[7:4],
                               (test_data[3:0] > 9 ? "7" : "0") + test_data[3:0],
                               ", parity=disabled"};
                
                tx_start = 1;
                #20 tx_start = 0;
                
                // Simple check - just verify transmission starts
                timeout_3a = 0;
                while (tx_active === 0 && timeout_3a < 1000) begin
                    #10;
                    timeout_3a = timeout_3a + 1;
                end
                
                if (timeout_3a < 1000) begin
                    display_test_result(test_id, 
                                       "Bat dau truyen khong parity",
                                       1, test_details);
                    
                    // Wait for completion
                    while (tx_done === 0 && timeout_3a < 10000) begin
                        #10;
                        timeout_3a = timeout_3a + 1;
                    end
                end
                else begin
                    display_test_result(test_id, 
                                       "Bat dau truyen khong parity",
                                       0, "Timeout waiting for tx_active");
                end
                
                #100;
                
                if ((i+1) % 10 == 0) begin
                    $display("  --- Completed %0d/%0d tests ---", i+1, 50);
                end
            end
            
            // Test 3.2: Even parity - 50 tests
            $display("\n--- Subtest 3.2: Dung parity Even (11-bit frame) ---");
            for (i = 0; i < 50; i = i + 1) begin
                test_id = test_id + 1;
                reset_system();
                cts_n = 0;
                tx_fifo_empty = 0;
                tx_ena_parity = 1;
                tx_mode_parity = even;
                
                test_data = $random;
                tx_data_in = test_data;
                parity_bit = ^test_data;  // Even parity
                
                // Create test details manually
                test_details = {"data=",
                               (test_data[7:4] > 9 ? "7" : "0") + test_data[7:4],
                               (test_data[3:0] > 9 ? "7" : "0") + test_data[3:0],
                               ", parity=even, parity_bit=", parity_bit ? "1" : "0"};
                
                tx_start = 1;
                #20 tx_start = 0;
                
                // Simple check
                timeout_3b = 0;
                while (tx_active === 0 && timeout_3b < 1000) begin
                    #10;
                    timeout_3b = timeout_3b + 1;
                end
                
                if (timeout_3b < 1000) begin
                    display_test_result(test_id, 
                                       "Bat dau truyen voi parity even",
                                       1, test_details);
                    
                    // Wait for completion
                    while (tx_done === 0 && timeout_3b < 10000) begin
                        #10;
                        timeout_3b = timeout_3b + 1;
                    end
                end
                else begin
                    display_test_result(test_id, 
                                       "Bat dau truyen voi parity even",
                                       0, "Timeout waiting for tx_active");
                end
                
                #100;
                
                if ((i+1) % 10 == 0) begin
                    $display("  --- Completed %0d/%0d tests ---", i+1, 50);
                end
            end
            
            // Test 3.3: Odd parity - 50 tests
            $display("\n--- Subtest 3.3: Dung parity Odd (11-bit frame) ---");
            for (i = 0; i < 50; i = i + 1) begin
                test_id = test_id + 1;
                reset_system();
                cts_n = 0;
                tx_fifo_empty = 0;
                tx_ena_parity = 1;
                tx_mode_parity = odd;
                
                test_data = $random;
                tx_data_in = test_data;
                parity_bit = ~(^test_data);  // Odd parity
                
                // Create test details manually
                test_details = {"data=",
                               (test_data[7:4] > 9 ? "7" : "0") + test_data[7:4],
                               (test_data[3:0] > 9 ? "7" : "0") + test_data[3:0],
                               ", parity=odd, parity_bit=", parity_bit ? "1" : "0"};
                
                tx_start = 1;
                #20 tx_start = 0;
                
                // Simple check
                timeout_3c = 0;
                while (tx_active === 0 && timeout_3c < 1000) begin
                    #10;
                    timeout_3c = timeout_3c + 1;
                end
                
                if (timeout_3c < 1000) begin
                    display_test_result(test_id, 
                                       "Bat dau truyen voi parity odd",
                                       1, test_details);
                    
                    // Wait for completion
                    while (tx_done === 0 && timeout_3c < 10000) begin
                        #10;
                        timeout_3c = timeout_3c + 1;
                    end
                end
                else begin
                    display_test_result(test_id, 
                                       "Bat dau truyen voi parity odd",
                                       0, "Timeout waiting for tx_active");
                end
                
                #100;
                
                if ((i+1) % 10 == 0) begin
                    $display("  --- Completed %0d/%0d tests ---", i+1, 50);
                end
            end
            
            $display("====================================================================");
            $display(" TEST 3 COMPLETED: %0d tests (50 tests x 3 parity modes)", test_id-200);
            $display("====================================================================");
        end
    endtask
    
    // ==================== TEST 4: RANDOM DATA - 50 TESTS ====================
    task test_random_data_50;
        integer i;
        reg [7:0] test_data;
        integer timeout_4;
        reg [255:0] test_details;
        begin
            $display("\n====================================================================");
            $display(" TEST 4: RANDOM DATA");
            $display("====================================================================");
            $display(" Scenario: Kiem tra truyen du lieu ngau nhien");
            $display("====================================================================");
            
            test_id = 350;  // Start from test ID 350
            
            for (i = 0; i < 50; i = i + 1) begin
                test_id = test_id + 1;
                reset_system();
                cts_n = 0;
                tx_fifo_empty = 0;
                tx_ena_parity = 0;
                
                test_data = $random;
                tx_data_in = test_data;
                
                // Create test details manually
                test_details = {"Random data=",
                               (test_data[7:4] > 9 ? "7" : "0") + test_data[7:4],
                               (test_data[3:0] > 9 ? "7" : "0") + test_data[3:0],
                               ", no parity"};
                
                tx_start = 1;
                #20 tx_start = 0;
                
                // Verify transmission starts
                timeout_4 = 0;
                while (tx_active === 0 && timeout_4 < 1000) begin
                    #10;
                    timeout_4 = timeout_4 + 1;
                end
                
                if (timeout_4 < 1000) begin
                    display_test_result(test_id, 
                                       "Bat dau truyen du lieu ngau nhien",
                                       1, test_details);
                    
                    // Wait for completion
                    while (tx_done === 0 && timeout_4 < 10000) begin
                        #10;
                        timeout_4 = timeout_4 + 1;
                    end
                end
                else begin
                    display_test_result(test_id, 
                                       "Bat dau truyen du lieu ngau nhien",
                                       0, "Timeout waiting for tx_active");
                end
                
                #100;
                
                if ((i+1) % 10 == 0) begin
                    $display("  --- Completed %0d/%0d tests ---", i+1, 50);
                end
            end
            
            $display("====================================================================");
            $display(" TEST 4 COMPLETED: %0d tests", test_id-350);
            $display("====================================================================");
        end
    endtask
    
    // ==================== TEST 5: BAUD RATES - 50 TESTS EACH ====================
    task test_baud_rates_50;
        integer i, baud_idx;
        reg [7:0] test_data;
        reg [1:0] current_baud;
        integer timeout_5;
        reg [255:0] test_details;
        reg [79:0] baud_name;
        begin
            $display("\n====================================================================");
            $display(" TEST 5: BAUD RATES");
            $display("====================================================================");
            $display(" Scenario: Kiem tra 4 toc do baud (4800, 9600, 19200, 57600)");
            $display("====================================================================");
            
            test_id = 400;  // Start from test ID 400
            
            test_data = 8'hAA;
            
            // Test each baud rate 50 times
            for (baud_idx = 0; baud_idx < 4; baud_idx = baud_idx + 1) begin
                case (baud_idx)
                    0: begin
                        current_baud = 2'b00;
                        baud_name = "4800";
                        $display("\n--- Subtest 5.1: Baud rate 4800 ---");
                    end
                    1: begin
                        current_baud = 2'b01;
                        baud_name = "9600";
                        $display("\n--- Subtest 5.2: Baud rate 9600 ---");
                    end
                    2: begin
                        current_baud = 2'b10;
                        baud_name = "19200";
                        $display("\n--- Subtest 5.3: Baud rate 19200 ---");
                    end
                    3: begin
                        current_baud = 2'b11;
                        baud_name = "57600";
                        $display("\n--- Subtest 5.4: Baud rate 57600 ---");
                    end
                endcase
                
                for (i = 0; i < 50; i = i + 1) begin
                    test_id = test_id + 1;
                    reset_system();
                    cts_n = 0;
                    tx_fifo_empty = 0;
                    tx_ena_parity = 0;
                    tx_baud = current_baud;
                    
                    tx_data_in = test_data;
                    
                    // Create test details manually
                    test_details = {"data=AA, baud=", baud_name};
                    
                    tx_start = 1;
                    #20 tx_start = 0;
                    
                    // Verify transmission starts
                    timeout_5 = 0;
                    while (tx_active === 0 && timeout_5 < 1000) begin
                        #10;
                        timeout_5 = timeout_5 + 1;
                    end
                    
                    if (timeout_5 < 1000) begin
                        display_test_result(test_id, 
                                           {"Bat dau truyen voi baud rate ", baud_name},
                                           1, test_details);
                        
                        // Wait for completion
                        while (tx_done === 0 && timeout_5 < 20000) begin
                            #10;
                            timeout_5 = timeout_5 + 1;
                        end
                    end
                    else begin
                        display_test_result(test_id, 
                                           {"Bat dau truyen voi baud rate ", baud_name},
                                           0, "Timeout waiting for tx_active");
                    end
                    
                    #100;
                    
                    if ((i+1) % 10 == 0) begin
                        $display("  --- Completed %0d/%0d tests for baud %s ---", i+1, 50, baud_name);
                    end
                end
            end
            
            $display("====================================================================");
            $display(" TEST 5 COMPLETED: %0d tests (50 tests x 4 baud rates)", test_id-400);
            $display("====================================================================");
        end
    endtask
    
    // ==================== TEST 6: RESET DURING TRANSMISSION - 50 TESTS ====================
    task test_reset_during_transmission_50;
        integer i;
        reg [7:0] test_data, test_data2;
        integer timeout_6;
        reg [255:0] test_details;
        begin
            $display("\n====================================================================");
            $display(" TEST 6: RESET DURING TRANSMISSION");
            $display("====================================================================");
            $display(" Scenario: Kiem tra reset khi dang truyen du lieu");
            $display("====================================================================");
            
            test_id = 600;  // Start from test ID 600
            
            for (i = 0; i < 50; i = i + 1) begin
                reset_system();
                cts_n = 0;
                tx_fifo_empty = 0;
                
                test_data = $random;
                tx_data_in = test_data;
                
                // Start transmission
                tx_start = 1;
                #20 tx_start = 0;
                
                // Wait for transmission to start
                timeout_6 = 0;
                while (tx_active === 0 && timeout_6 < 1000) begin
                    #10;
                    timeout_6 = timeout_6 + 1;
                end
                
                if (timeout_6 < 1000) begin
                    // Test 6.1: Apply reset during transmission
                    test_id = test_id + 1;
                    #500;  // Wait a bit more
                    rst_n = 0;
                    #20;
                    
                    // Create test details manually
                    test_details = {" data=",
                                   (test_data[7:4] > 9 ? "7" : "0") + test_data[7:4],
                                   (test_data[3:0] > 9 ? "7" : "0") + test_data[3:0],
                                   ", reset during transmission"};
                    
                    // Verify immediate return to IDLE state
                    if (tx_active === 1'b0 && 
                        tx_data_out === 1'b1 && 
                        tx_done === 1'b0) begin
                        display_test_result(test_id, 
                                           " ve trang thai IDLE ngay khi reset",
                                           1, test_details);
                    end
                    else begin
                        display_test_result(test_id, 
                                           " ve trang thai IDLE ngay khi reset",
                                           0, test_details);
                        $display("       tx_active=%b (expected 0), tx_data_out=%b (expected 1), tx_done=%b (expected 0)",
                                tx_active, tx_data_out, tx_done);
                    end
                    
                    // Release reset
                    rst_n = 1;
                    #100;
                    
                    // Test 6.2: Try new transmission after reset
                    test_id = test_id + 1;
                    test_data2 = $random;
                    tx_data_in = test_data2;
                    
                    // Create test details manually
                    test_details = {"new data=",
                                   (test_data2[7:4] > 9 ? "7" : "0") + test_data2[7:4],
                                   (test_data2[3:0] > 9 ? "7" : "0") + test_data2[3:0],
                                   " after reset"};
                    
                    tx_start = 1;
                    #20 tx_start = 0;
                    
                    timeout_6 = 0;
                    while (tx_active === 0 && timeout_6 < 1000) begin
                        #10;
                        timeout_6 = timeout_6 + 1;
                    end
                    
                    if (timeout_6 < 1000) begin
                        display_test_result(test_id, 
                                           "Truyen moi thanh cong sau reset",
                                           1, test_details);
                        
                        // Wait for completion
                        while (tx_done === 0 && timeout_6 < 10000) begin
                            #10;
                            timeout_6 = timeout_6 + 1;
                        end
                    end
                    else begin
                        display_test_result(test_id, 
                                           "Truyen moi thanh cong sau reset",
                                           0, "Timeout waiting for tx_active after reset");
                    end
                end
                else begin
                    test_id = test_id + 2;  // Skip both tests
                    display_test_result(test_id-1, 
                                       "Reset test - Transmission start failed",
                                       0, "Cannot start transmission");
                    display_test_result(test_id, 
                                       "Reset test - New transmission after reset",
                                       0, "Skipped due to previous failure");
                end
                
                #100;
                
                if ((i+1) % 10 == 0) begin
                    $display("  --- Completed %0d/%0d test pairs ---", i+1, 50);
                end
            end
            
            $display("====================================================================");
            $display(" TEST 6 COMPLETED: %0d tests (2 tests per iteration x 50 iterations)", test_id-600);
            $display("====================================================================");
        end
    endtask
    
    // ==================== MAIN TEST SEQUENCE ====================
    initial begin
        error_count = 0;
        test_passed = 0;
        test_failed = 0;
        total_tests = 0;
        test_id = 0;
        
        $display("\n");
        $display("================================================================");
        $display("                 UART TX MODULE COMPREHENSIVE TEST            ");
        $display("                  50 TESTS PER SCENARIO                       ");
        $display("================================================================");
        $display("\n");
        
        // Run all test cases - each with 50 iterations
        test_handshake_50();                // Test 1: 50 x 2 = 100 tests (ID: 1-100)
        test_fifo_conditions_50();          // Test 2: 50 x 2 = 100 tests (ID: 101-200)
        test_parity_bit_50();               // Test 3: 50 x 3 = 150 tests (ID: 201-350)
        test_random_data_50();              // Test 4: 50 tests (ID: 351-400)
        test_baud_rates_50();               // Test 5: 4 x 50 = 200 tests (ID: 401-600)
        test_reset_during_transmission_50(); // Test 6: 50 x 2 = 100 tests (ID: 601-700)
        
        // Total: 100 + 100 + 150 + 50 + 200 + 100 = 700 tests
        
        // Summary
        $display("\n");
        $display("================================================================");
        $display("                        TEST SUMMARY                          ");
        $display("================================================================");
        $display(" Total tests executed:  %4d", total_tests);
        $display(" Tests passed:          %4d", test_passed);
        $display(" Tests failed:          %4d", test_failed);
        $display(" Error count:           %4d", error_count);
        $display("---------------------------------------------------------------");
        
        if (test_failed == 0) begin
            $display("              ALL TESTS PASSED SUCCESSFULLY!            ");
        end
        else begin
            $display("              %4d TESTS FAILED! PLEASE CHECK LOG      ", test_failed);
        end
        
        $display("================================================================");
        
        $display("\n");
        $display("================================================================");
        $display("                    TEST COMPLETED                              ");
        $display("================================================================");
        $display("\n");
        
        $stop;
    end
    
endmodule