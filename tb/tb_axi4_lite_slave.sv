`timescale 1ns/1ps

module tb_axi4_lite_slave;

    // Clock and reset
    logic ACLK;
    logic ARESETn;

    // Write address channel
    logic [31:0] AWADDR;
    logic [2:0]  AWPROT;
    logic AWVALID;
    logic AWREADY;

    // Write data channel
    logic [31:0] WDATA;
    logic [3:0]  WSTRB;
    logic WVALID;
    logic WREADY;

    // Write response channel
    logic [1:0] BRESP;
    logic BVALID;
    logic BREADY;

    // Read address channel
    logic [31:0] ARADDR;
    logic [2:0]  ARPROT;
    logic ARVALID;
    logic ARREADY;

    // Read data channel
    logic [31:0] RDATA;
    logic [1:0]  RRESP;
    logic RVALID;
    logic RREADY;

    // AXI response codes
    localparam OKAY   = 2'b00;
    localparam SLVERR = 2'b10;
    localparam DECERR = 2'b11;

    // Verification counters
    integer checks = 0;
    integer errors = 0;
    integer tests_passed = 0;
    integer previous_errors;

    // Scoreboard
    logic [31:0] model [0:3];

    // Temporary variables
    logic [31:0] saved_data;
    logic [1:0] saved_bresp;
    logic [1:0] saved_rresp;

    logic [31:0] random_addr;
    logic [31:0] random_data;
    logic [3:0] random_strb;

    integer random_order;
    integer random_delay;
    integer random_index;
    integer random_reads = 0;
    integer random_writes = 0;

    integer aw_count = 0;
    integer w_count  = 0;
    integer b_count  = 0;
    integer ar_count = 0;
    integer r_count  = 0;

    integer base_aw;
    integer base_w;
    integer base_b;
    integer base_ar;
    integer base_r;

    // DUT instantiation
    axi4_lite_slave dut (
        .ACLK    (ACLK),
        .ARESETn (ARESETn),

        .AWADDR  (AWADDR),
        .AWPROT  (AWPROT),
        .AWVALID (AWVALID),
        .AWREADY (AWREADY),

        .WDATA   (WDATA),
        .WSTRB   (WSTRB),
        .WVALID  (WVALID),
        .WREADY  (WREADY),

        .BRESP   (BRESP),
        .BVALID  (BVALID),
        .BREADY  (BREADY),

        .ARADDR  (ARADDR),
        .ARPROT  (ARPROT),
        .ARVALID (ARVALID),
        .ARREADY (ARREADY),

        .RDATA   (RDATA),
        .RRESP   (RRESP),
        .RVALID  (RVALID),
        .RREADY  (RREADY)
    );

    // Clock generation: 100 MHz
    initial ACLK = 0;
    always #5 ACLK = ~ACLK;

    // Count completed handshakes
    always @(posedge ACLK) begin
        if (ARESETn) begin
            if (AWVALID && AWREADY)
                aw_count = aw_count + 1;

            if (WVALID && WREADY)
                w_count = w_count + 1;

            if (BVALID && BREADY)
                b_count = b_count + 1;

            if (ARVALID && ARREADY)
                ar_count = ar_count + 1;

            if (RVALID && RREADY)
                r_count = r_count + 1;
        end
    end

    // =========================================
    // TASK 1: Check result
    // =========================================

    task automatic check_result(
        input logic condition,
        input string message
    );
        begin
            checks = checks + 1;

            if (condition === 1'b1)
                $display("PASS: %s", message);
            else begin
                errors = errors + 1;
                $display("FAIL: %s", message);
            end
        end
    endtask

    // =========================================
    // TASK 2: Start test
    // =========================================

    task automatic start_test(
        input integer number,
        input string name
    );
        begin
            previous_errors = errors;

            $display("\n================================");
            $display("TEST %0d: %s", number, name);
            $display("================================");
        end
    endtask

    // =========================================
    // TASK 3: End test
    // =========================================

    task automatic end_test(
        input integer number
    );
        begin
            if (errors == previous_errors) begin
                tests_passed = tests_passed + 1;
                $display("TEST %0d PASSED", number);
            end
            else
                $display("TEST %0d FAILED", number);
        end
    endtask

    // =========================================
    // TASK 4: Apply reset
    // =========================================

    task automatic apply_reset;
        begin
            @(negedge ACLK);

            ARESETn = 0;

            AWVALID = 0;
            WVALID  = 0;
            BREADY  = 0;
            ARVALID = 0;
            RREADY  = 0;

            repeat (3) @(negedge ACLK);

            model[0] = 32'h00000000;
            model[1] = 32'h00000000;
            model[2] = 32'h00000000;
            model[3] = 32'h12345678;

            check_result(
                (BVALID === 1'b0) &&
                (RVALID === 1'b0),
                "VALID outputs low during reset"
            );

            ARESETn = 1;

            @(negedge ACLK);

            check_result(
                (BVALID === 1'b0) &&
                (RVALID === 1'b0),
                "No stale VALID after reset"
            );
        end
    endtask

    // =========================================
    // TASK 5: Send write address
    // =========================================

    task automatic send_aw(
        input logic [31:0] addr
    );
        begin
            @(negedge ACLK);

            AWADDR  = addr;
            AWVALID = 1;

            @(posedge ACLK);

            while (AWREADY !== 1'b1)
                @(posedge ACLK);

            @(negedge ACLK);

            AWVALID = 0;
        end
    endtask

    // =========================================
    // TASK 6: Send write data
    // =========================================

    task automatic send_w(
        input logic [31:0] data,
        input logic [3:0] strb
    );
        begin
            @(negedge ACLK);

            WDATA  = data;
            WSTRB  = strb;
            WVALID = 1;

            @(posedge ACLK);

            while (WREADY !== 1'b1)
                @(posedge ACLK);

            @(negedge ACLK);

            WVALID = 0;
        end
    endtask

    // =========================================
    // TASK 7: Receive write response
    // =========================================

    task automatic receive_b(
        input logic [1:0] expected_resp
    );
        begin
            @(negedge ACLK);

            BREADY = 1;

            @(posedge ACLK);

            while (BVALID !== 1'b1)
                @(posedge ACLK);

            $display("BRESP Expected=%b Actual=%b",
                     expected_resp, BRESP);

            check_result(
                BRESP === expected_resp,
                "Write response correct"
            );

            @(negedge ACLK);

            BREADY = 0;
        end
    endtask

    // =========================================
    // TASK 8: Complete AXI write
    //
    // order = 0: AW and W together
    // order = 1: Address first
    // order = 2: Data first
    // =========================================

    task automatic axi_write(
        input logic [31:0] addr,
        input logic [31:0] data,
        input logic [3:0] strb,
        input integer order,
        input integer delay_cycles
    );

        logic [1:0] expected_resp;
        integer index;

        begin

            case (addr)
                32'h00,
                32'h04,
                32'h08: expected_resp = OKAY;

                32'h0C: expected_resp = SLVERR;

                default: expected_resp = DECERR;
            endcase

            case (order)

                1: begin
                    send_aw(addr);

                    repeat (delay_cycles)
                        @(negedge ACLK);

                    send_w(data, strb);
                end

                2: begin
                    send_w(data, strb);

                    repeat (delay_cycles)
                        @(negedge ACLK);

                    send_aw(addr);
                end

                default: begin
                    fork
                        send_aw(addr);
                        send_w(data, strb);
                    join
                end

            endcase

            // Optional response delay
            repeat (delay_cycles)
                @(negedge ACLK);

            receive_b(expected_resp);

            // Update expected-value scoreboard
            if (expected_resp == OKAY) begin

                index = addr / 4;

                for (int b = 0; b < 4; b++) begin
                    if (strb[b])
                        model[index][b*8 +: 8] =
                            data[b*8 +: 8];
                end

            end

        end
    endtask

    // =========================================
    // TASK 9: Send read address
    // =========================================

    task automatic send_ar(
        input logic [31:0] addr
    );
        begin
            @(negedge ACLK);

            ARADDR  = addr;
            ARVALID = 1;

            @(posedge ACLK);

            while (ARREADY !== 1'b1)
                @(posedge ACLK);

            @(negedge ACLK);

            ARVALID = 0;
        end
    endtask

    // =========================================
    // TASK 10: Receive read response
    // =========================================

    task automatic receive_r(
        input logic [31:0] expected_data,
        input logic [1:0] expected_resp
    );
        begin
            @(negedge ACLK);

            RREADY = 1;

            @(posedge ACLK);

            while (RVALID !== 1'b1)
                @(posedge ACLK);

            $display("RDATA Expected=%h Actual=%h",
                     expected_data, RDATA);

            $display("RRESP Expected=%b Actual=%b",
                     expected_resp, RRESP);

            check_result(
                RDATA === expected_data,
                "Read data correct"
            );

            check_result(
                RRESP === expected_resp,
                "Read response correct"
            );

            @(negedge ACLK);

            RREADY = 0;
        end
    endtask

    // =========================================
    // TASK 11: Complete AXI read
    // =========================================

    task automatic axi_read(
        input logic [31:0] addr,
        input integer delay_cycles
    );

        logic [31:0] expected_data;
        logic [1:0] expected_resp;

        begin

            case (addr)

                32'h00: begin
                    expected_data = model[0];
                    expected_resp = OKAY;
                end

                32'h04: begin
                    expected_data = model[1];
                    expected_resp = OKAY;
                end

                32'h08: begin
                    expected_data = model[2];
                    expected_resp = OKAY;
                end

                32'h0C: begin
                    expected_data = model[3];
                    expected_resp = OKAY;
                end

                default: begin
                    expected_data = 32'h00000000;
                    expected_resp = DECERR;
                end

            endcase

            send_ar(addr);

            repeat (delay_cycles)
                @(negedge ACLK);

            receive_r(
                expected_data,
                expected_resp
            );

        end
    endtask

    // =========================================
    // TASK 12: Check entire register bank
    // =========================================

    task automatic check_all_registers;
        begin
            axi_read(32'h00, 0);
            axi_read(32'h04, 0);
            axi_read(32'h08, 0);
            axi_read(32'h0C, 0);
        end
    endtask

    // =========================================
    // MAIN TEST SEQUENCE
    // =========================================

    initial begin

        $dumpfile("dump.vcd");
        $dumpvars(0, tb_axi4_lite_slave);

        // Initialize all master signals
        ARESETn = 0;

        AWADDR  = 0;
        AWPROT  = 0;
        AWVALID = 0;

        WDATA   = 0;
        WSTRB   = 0;
        WVALID  = 0;

        BREADY  = 0;

        ARADDR  = 0;
        ARPROT  = 0;
        ARVALID = 0;

        RREADY  = 0;

        saved_data  = 0;
        saved_bresp = 0;
        saved_rresp = 0;

        // =====================================
        // TEST 1: RESET
        // =====================================

        start_test(1, "RESET");

        apply_reset();

        check_all_registers();

        end_test(1);

        // =====================================
        // TEST 2: FULL WRITE AND READ
        // =====================================

        start_test(2, "FULL WRITE AND READ");

        axi_write(32'h00, 32'hAABBCCDD,
                  4'hF, 0, 0);

        axi_write(32'h04, 32'h11223344,
                  4'hF, 0, 0);

        axi_write(32'h08, 32'hDEADBEEF,
                  4'hF, 0, 0);

        check_all_registers();

        end_test(2);

        // =====================================
        // TEST 3: ALL WSTRB PATTERNS
        // =====================================

        start_test(3, "ALL 16 WSTRB PATTERNS");

        for (int r = 0; r < 3; r++) begin

            for (int s = 0; s < 16; s++) begin

                // Restore initial value
                axi_write(r*4, 32'h11223344,
                          4'hF, 0, 0);

                // Apply selected strobe
                axi_write(r*4, 32'hAABBCCDD,
                          s[3:0], 0, 0);

                $display("REG%0d WSTRB=%04b",
                         r, s[3:0]);

                axi_read(r*4, 0);

            end

        end

        check_all_registers();

        end_test(3);

        // =====================================
        // TEST 4: READ-ONLY REGISTER
        // =====================================

        start_test(4, "READ-ONLY REGISTER");

        axi_write(32'h0C, 32'hFFFFFFFF,
                  4'hF, 0, 0);

        check_all_registers();

        end_test(4);

        // =====================================
        // TEST 5: UNMAPPED ADDRESSES
        // =====================================

        start_test(5, "UNMAPPED ADDRESSES");

        axi_write(32'h10, 32'hFFFFFFFF,
                  4'hF, 0, 0);

        axi_read(32'h10, 0);

        axi_write(32'h20, 32'h12345678,
                  4'hF, 0, 0);

        axi_read(32'h20, 0);

        axi_write(32'h100, 32'hDEADBEEF,
                  4'hF, 0, 0);

        axi_read(32'h100, 0);

        check_all_registers();

        end_test(5);

        // =====================================
        // TEST 6: AW/W ARRIVAL ORDER
        // =====================================

        start_test(6, "AW AND W ARRIVAL ORDER");

        // Address first
        axi_write(32'h00, 32'h11111111,
                  4'hF, 1, 4);

        axi_read(32'h00, 0);

        // Data first
        axi_write(32'h04, 32'h22222222,
                  4'hF, 2, 4);

        axi_read(32'h04, 0);

        // Address and data together
        axi_write(32'h08, 32'h33333333,
                  4'hF, 0, 0);

        axi_read(32'h08, 0);

        end_test(6);

        // =====================================
        // TEST 7: BACKPRESSURE
        // =====================================

        start_test(7, "READ AND WRITE BACKPRESSURE");

        // Write response backpressure
        BREADY = 0;

        fork
            send_aw(32'h00);
            send_w(32'h87654321, 4'hF);
        join

        wait (BVALID === 1'b1);

        saved_bresp = BRESP;

        repeat (8) begin

            @(negedge ACLK);

            check_result(
                (BVALID === 1'b1) &&
                (BRESP === saved_bresp),
                "Write response remains stable"
            );

        end

        receive_b(OKAY);

        model[0] = 32'h87654321;

        axi_read(32'h00, 0);

        // Read response backpressure
        RREADY = 0;

        send_ar(32'h00);

        wait (RVALID === 1'b1);

        saved_data  = RDATA;
        saved_rresp = RRESP;

        repeat (8) begin

            @(negedge ACLK);

            check_result(
                (RVALID === 1'b1) &&
                (RDATA === saved_data) &&
                (RRESP === saved_rresp),
                "Read response remains stable"
            );

        end

        // Write same register during stalled read
        axi_write(32'h00, 32'hCAFEBABE,
                  4'hF, 0, 0);

        check_result(
            (RVALID === 1'b1) &&
            (RDATA === saved_data) &&
            (RRESP === saved_rresp),
            "Pending read unchanged during write"
        );

        receive_r(32'h87654321, OKAY);

        axi_read(32'h00, 0);

        end_test(7);

        // =====================================
        // TEST 8: BACK-TO-BACK TRANSACTIONS
        // =====================================

        start_test(8, "BACK-TO-BACK TRANSACTIONS");

        base_aw = aw_count;
        base_w  = w_count;
        base_b  = b_count;
        base_ar = ar_count;
        base_r  = r_count;

        // Consecutive writes without extra delays
        for (int i = 0; i < 20; i++) begin

            axi_write((i%3)*4,
                      32'h10000000+i,
                      4'hF, 0, 0);

        end

        // Consecutive reads without extra delays
        for (int i = 0; i < 20; i++) begin

            axi_read((i%3)*4, 0);

        end

        check_result(
            (aw_count-base_aw == 20) &&
            (w_count-base_w == 20) &&
            (b_count-base_b == 20),
            "No lost or duplicated write transfers"
        );

        check_result(
            (ar_count-base_ar == 20) &&
            (r_count-base_r == 20),
            "No lost or duplicated read transfers"
        );

        check_all_registers();

        end_test(8);

        // =====================================
        // TEST 9: SIMULTANEOUS READ AND WRITE
        // =====================================

        start_test(9, "SIMULTANEOUS READ AND WRITE");

        // Read and write different registers
        for (int i = 0; i < 10; i++) begin

            fork

                axi_write(32'h00,
                          32'hABC00000+i,
                          4'hF, 0, 0);

                axi_read(32'h08, 0);

            join

            axi_read(32'h00, 0);

        end

        check_all_registers();

        end_test(9);

        // =====================================
        // TEST 10: RESET MID-TRANSACTION
        // =====================================

        start_test(10, "RESET MID-TRANSACTION");

        // Case A: Reset after address handshake
        send_aw(32'h00);

        apply_reset();

        check_all_registers();

        // Verify recovery
        axi_write(32'h04, 32'h1234ABCD,
                  4'hF, 0, 0);

        axi_read(32'h04, 0);

        // Case B: Reset after data handshake
        send_w(32'hFFFFFFFF, 4'hF);

        apply_reset();

        check_all_registers();

        // Case C: Reset with pending write response
        BREADY = 0;

        fork
            send_aw(32'h00);
            send_w(32'hDEADBEEF, 4'hF);
        join

        wait (BVALID === 1'b1);

        apply_reset();

        check_all_registers();

        // Case D: Reset with pending read response
        axi_write(32'h08, 32'hAABBCCDD,
                  4'hF, 0, 0);

        RREADY = 0;

        send_ar(32'h08);

        wait (RVALID === 1'b1);

        apply_reset();

        check_all_registers();

        // Final recovery check
        axi_write(32'h00, 32'h55AA55AA,
                  4'hF, 0, 0);

        axi_read(32'h00, 0);

        end_test(10);

        // =====================================
        // TEST 11: RANDOM READ/WRITE LOOP
        // =====================================

        start_test(11, "500 RANDOM ACCESSES");

        for (int n = 0; n < 500; n++) begin

            random_index = $urandom_range(4, 0);

            case (random_index)
                0: random_addr = 32'h00;
                1: random_addr = 32'h04;
                2: random_addr = 32'h08;
                3: random_addr = 32'h0C;
                4: random_addr = 32'h20;
            endcase

            random_data  = $urandom;
            random_strb  = $urandom_range(15, 0);
            random_order = $urandom_range(2, 0);
            random_delay = $urandom_range(5, 0);

            $display("\nRandom access %0d", n+1);

            if ($urandom_range(1, 0) == 1) begin

                random_writes = random_writes + 1;

                axi_write(
                    random_addr,
                    random_data,
                    random_strb,
                    random_order,
                    random_delay
                );

            end
            else begin

                random_reads = random_reads + 1;

                axi_read(
                    random_addr,
                    random_delay
                );

            end

        end

        // Final scoreboard verification
        check_all_registers();

        check_result(
            random_reads + random_writes == 500,
            "All 500 random accesses completed"
        );

        end_test(11);

        // =====================================
        // FINAL SIMULATION SUMMARY
        // =====================================

        $display("\n================================");
        $display("     FINAL SIMULATION SUMMARY");
        $display("================================");

        $display("Total Tests     = 11");
        $display("Passed Tests    = %0d", tests_passed);
        $display("Failed Tests    = %0d", 11-tests_passed);

        $display("Total Checks    = %0d", checks);
        $display("Passed Checks   = %0d", checks-errors);
        $display("Total Errors    = %0d", errors);

        $display("Random Reads    = %0d", random_reads);
        $display("Random Writes   = %0d", random_writes);

        $display("Random Accesses = %0d",
                 random_reads + random_writes);

        if ((errors == 0) &&
            (tests_passed == 11)) begin

            $display("ALL 11 TESTS PASSED");
            $display("ALL TESTS PASSED");
            $display("================================");

            $finish;

        end
        else begin

            $display("SIMULATION FAILED");

            $fatal(1, "Verification failed");

        end

    end

    // =========================================
    // SIMULATION WATCHDOG
    // =========================================

    initial begin

        #1000000;

        $fatal(1, "ERROR: Simulation timeout");

    end

endmodule