`timescale 1ns/1ps

// Self-Checking Testbench & Performance Comparison for 5-Port VC NoC Router
// Compares ARB_MODE=0 (Basic Round-Robin) vs ARB_MODE=1 (Congestion-Aware Adaptive)
module tb_noc_router;

    localparam FLIT_W     = 16;
    localparam FIFO_DEPTH = 4;

    // Port IDs
    localparam [2:0] P_N = 3'd0;
    localparam [2:0] P_S = 3'd1;
    localparam [2:0] P_E = 3'd2;
    localparam [2:0] P_W = 3'd3;
    localparam [2:0] P_L = 3'd4;

    reg clk;
    reg rst_n;

    reg  [4:0]          b_in_valid, a_in_valid;
    reg  [4:0]          b_in_vc,    a_in_vc;
    reg  [5*FLIT_W-1:0] b_in_flit,  a_in_flit;
    wire [9:0]          b_in_ready, a_in_ready;

    wire [4:0]          b_out_valid, a_out_valid;
    wire [4:0]          b_out_vc,    a_out_vc;
    wire [5*FLIT_W-1:0] b_out_flit,  a_out_flit;
    reg  [9:0]          out_ready;

    noc_router #(
        .FLIT_W     (FLIT_W),
        .FIFO_DEPTH (FIFO_DEPTH),
        .CUR_X      (2'd1),
        .CUR_Y      (2'd1),
        .ARB_MODE   (0)
    ) u_router_basic (
        .clk       (clk),
        .rst_n     (rst_n),
        .in_valid  (b_in_valid),
        .in_vc     (b_in_vc),
        .in_flit   (b_in_flit),
        .in_ready  (b_in_ready),
        .out_valid (b_out_valid),
        .out_vc    (b_out_vc),
        .out_flit  (b_out_flit),
        .out_ready (out_ready)
    );

    noc_router #(
        .FLIT_W     (FLIT_W),
        .FIFO_DEPTH (FIFO_DEPTH),
        .CUR_X      (2'd1),
        .CUR_Y      (2'd1),
        .ARB_MODE   (1)
    ) u_router_adapt (
        .clk       (clk),
        .rst_n     (rst_n),
        .in_valid  (a_in_valid),
        .in_vc     (a_in_vc),
        .in_flit   (a_in_flit),
        .in_ready  (a_in_ready),
        .out_valid (a_out_valid),
        .out_vc    (a_out_vc),
        .out_flit  (a_out_flit),
        .out_ready (out_ready)
    );

    // 100 MHz clock (10 ns period)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Flit format: [15:14]=dst_x, [13:12]=dst_y, [11:8]=src_id, [7:0]=payload
    function [FLIT_W-1:0] make_flit;
        input [1:0] dx;
        input [1:0] dy;
        input [3:0] src;
        input [7:0] pay;
        begin
            make_flit = {dx, dy, src, pay};
        end
    endfunction

    function [2:0] expected_port;
        input [1:0] dx;
        input [1:0] dy;
        begin
            if (dx > 2'd1)      expected_port = P_E;
            else if (dx < 2'd1) expected_port = P_W;
            else if (dy > 2'd1) expected_port = P_N;
            else if (dy < 2'd1) expected_port = P_S;
            else                expected_port = P_L;
        end
    endfunction

    integer errors;
    integer i, p;

    task reset_all;
        begin
            rst_n      = 1'b0;
            b_in_valid = 5'b0;
            a_in_valid = 5'b0;
            b_in_vc    = 5'b0;
            a_in_vc    = 5'b0;
            b_in_flit  = {5*FLIT_W{1'b0}};
            a_in_flit  = {5*FLIT_W{1'b0}};
            out_ready  = 10'b11_1111_1111;
            repeat (4) @(posedge clk);
            @(negedge clk);
            rst_n = 1'b1;
        end
    endtask

    // Drive one single-flit test and sample outputs right before each posedge clk
    task send_and_check;
        input [2:0] in_p;
        input       vc;
        input [1:0] dx;
        input [1:0] dy;
        input [7:0] tag;
        reg [FLIT_W-1:0] flit_val;
        reg [2:0]        exp_o;
        integer          timeout;
        reg              seen_b, seen_a;
        begin
            flit_val = make_flit(dx, dy, {1'b0, in_p}, tag);
            exp_o    = expected_port(dx, dy);

            @(negedge clk);
            b_in_valid = (5'b00001 << in_p);
            a_in_valid = (5'b00001 << in_p);
            b_in_vc    = (vc ? (5'b00001 << in_p) : 5'b0);
            a_in_vc    = (vc ? (5'b00001 << in_p) : 5'b0);
            b_in_flit[in_p*FLIT_W +: FLIT_W] = flit_val;
            a_in_flit[in_p*FLIT_W +: FLIT_W] = flit_val;
            @(posedge clk); // FIFO captures flit

            @(negedge clk);
            b_in_valid = 5'b0;
            a_in_valid = 5'b0;

            seen_b  = 1'b0;
            seen_a  = 1'b0;
            timeout = 0;
            while ((!seen_b || !seen_a) && timeout < 10) begin
                #1; // Settled before upcoming posedge clk
                if (b_out_valid[exp_o] && b_out_vc[exp_o] == vc &&
                    b_out_flit[exp_o*FLIT_W +: FLIT_W] == flit_val) begin
                    seen_b = 1'b1;
                end
                if (a_out_valid[exp_o] && a_out_vc[exp_o] == vc &&
                    a_out_flit[exp_o*FLIT_W +: FLIT_W] == flit_val) begin
                    seen_a = 1'b1;
                end
                @(posedge clk);
                @(negedge clk);
                timeout = timeout + 1;
            end

            if (!seen_b || !seen_a) begin
                $display("FAIL [Routing] in=%0d vc=%0d dst=(%0d,%0d) exp_out=%0d seen_b=%0d seen_a=%0d",
                         in_p, vc, dx, dy, exp_o, seen_b, seen_a);
                errors = errors + 1;
            end
        end
    endtask

    // Benchmark source queues
    localparam QSIZE = 512;
    reg [FLIT_W-1:0] b_src_flit [0:4][0:QSIZE-1];
    reg              b_src_vc   [0:4][0:QSIZE-1];
    integer          b_q_head   [0:4];
    integer          b_q_tail   [0:4];

    reg [FLIT_W-1:0] a_src_flit [0:4][0:QSIZE-1];
    reg              a_src_vc   [0:4][0:QSIZE-1];
    integer          a_q_head   [0:4];
    integer          a_q_tail   [0:4];

    integer gen_time_b [0:4][0:255];
    integer gen_time_a [0:4][0:255];
    reg [7:0] seq_cnt  [0:4];

    integer b_sent, b_recv, b_lat_sum, b_lat_max, b_stalls;
    integer a_sent, a_recv, a_lat_sum, a_lat_max, a_stalls;
    integer sim_cycles;
    integer seed;

    task enqueue_both;
        input [2:0] p_idx;
        input       vc_idx;
        input [1:0] dx;
        input [1:0] dy;
        input integer g_cyc;
        reg [7:0] sid;
        reg [FLIT_W-1:0] fl;
        begin
            sid = seq_cnt[p_idx];
            seq_cnt[p_idx] = seq_cnt[p_idx] + 8'd1;
            fl = make_flit(dx, dy, {1'b0, p_idx}, sid);

            if (((b_q_tail[p_idx] + 1) % QSIZE) != b_q_head[p_idx]) begin
                b_src_flit[p_idx][b_q_tail[p_idx]] = fl;
                b_src_vc[p_idx][b_q_tail[p_idx]]   = vc_idx;
                b_q_tail[p_idx] = (b_q_tail[p_idx] + 1) % QSIZE;
                gen_time_b[p_idx][sid] = g_cyc;
            end
            if (((a_q_tail[p_idx] + 1) % QSIZE) != a_q_head[p_idx]) begin
                a_src_flit[p_idx][a_q_tail[p_idx]] = fl;
                a_src_vc[p_idx][a_q_tail[p_idx]]   = vc_idx;
                a_q_tail[p_idx] = (a_q_tail[p_idx] + 1) % QSIZE;
                gen_time_a[p_idx][sid] = g_cyc;
            end
        end
    endtask

    reg vc1_bypassed, vc0_drained;
    integer lat_val;
    integer fd;
    reg [2:0] src_p;
    reg [7:0] rx_sid;
    reg [1:0] tgt_x, tgt_y;
    reg       tgt_vc;

    initial begin
        $dumpfile("sim/noc_router.vcd");
        $dumpvars(0, tb_noc_router);

        errors = 0;
        seed   = 32'h1357_2468;

        $display("============================================================");
        $display("  5-PORT NOC ROUTER (2 VCs) - VERIFICATION & BENCHMARK");
        $display("============================================================");

        // ------------------------------------------------------------------
        // TEST 1: All-port XY Routing Verification
        // ------------------------------------------------------------------
        reset_all();
        send_and_check(P_N, 1'b0, 2'd1, 2'd0, 8'hA1); // North -> South
        send_and_check(P_S, 1'b1, 2'd1, 2'd2, 8'hA2); // South -> North (VC1)
        send_and_check(P_E, 1'b0, 2'd0, 2'd1, 8'hA3); // East  -> West
        send_and_check(P_W, 1'b1, 2'd2, 2'd1, 8'hA4); // West  -> East  (VC1)
        send_and_check(P_L, 1'b0, 2'd1, 2'd1, 8'hA5); // Local -> Local
        send_and_check(P_L, 1'b1, 2'd2, 2'd2, 8'hA6); // (2,2) -> East  (VC1)
        send_and_check(P_N, 1'b1, 2'd0, 2'd0, 8'hA7); // (0,0) -> West  (VC1)
        if (errors == 0)
            $display("[PASS] Test 1: XY Routing across all 5 ports and both VCs");

        // ------------------------------------------------------------------
        // TEST 2: Virtual Channel HoL-Blocking Avoidance
        // ------------------------------------------------------------------
        reset_all();
        @(negedge clk);
        out_ready[P_E*2 + 0] = 1'b0; // Block East VC0 downstream
        out_ready[P_E*2 + 1] = 1'b1; // Keep East VC1 ready

        // Send VC0 packet from North -> East
        b_in_valid = 5'b00001;
        a_in_valid = 5'b00001;
        b_in_vc    = 5'b00000;
        a_in_vc    = 5'b00000;
        b_in_flit[0 +: FLIT_W] = make_flit(2'd2, 2'd1, 4'd0, 8'hB0);
        a_in_flit[0 +: FLIT_W] = make_flit(2'd2, 2'd1, 4'd0, 8'hB0);
        @(posedge clk);

        // Next cycle send VC1 packet from SAME North port -> East
        @(negedge clk);
        b_in_vc    = 5'b00001;
        a_in_vc    = 5'b00001;
        b_in_flit[0 +: FLIT_W] = make_flit(2'd2, 2'd1, 4'd0, 8'hB1);
        a_in_flit[0 +: FLIT_W] = make_flit(2'd2, 2'd1, 4'd0, 8'hB1);
        @(posedge clk);

        @(negedge clk);
        b_in_valid = 5'b0;
        a_in_valid = 5'b0;

        vc1_bypassed = 1'b0;
        for (i = 0; i < 4; i = i + 1) begin
            #1;
            if (b_out_valid[P_E] && b_out_vc[P_E] == 1'b1 &&
                b_out_flit[P_E*FLIT_W +: FLIT_W] == make_flit(2'd2, 2'd1, 4'd0, 8'hB1) &&
                a_out_valid[P_E] && a_out_vc[P_E] == 1'b1) begin
                vc1_bypassed = 1'b1;
            end
            @(posedge clk);
            @(negedge clk);
        end
        if (!vc1_bypassed) begin
            $display("FAIL [VC Isolation] VC1 failed to bypass blocked VC0!");
            errors = errors + 1;
        end else begin
            $display("[PASS] Test 2: VC1 bypassed blocked VC0 (zero HoL blocking)");
        end

        // Release East VC0 and confirm blocked VC0 drains
        out_ready[P_E*2 + 0] = 1'b1;
        #1;
        vc0_drained = (b_out_valid[P_E] && b_out_vc[P_E] == 1'b0 &&
                       b_out_flit[P_E*FLIT_W +: FLIT_W] == make_flit(2'd2, 2'd1, 4'd0, 8'hB0) &&
                       a_out_valid[P_E] && a_out_vc[P_E] == 1'b0);
        @(posedge clk);
        if (!vc0_drained) begin
            $display("FAIL [VC Drain] Blocked VC0 did not drain after ready restored!");
            errors = errors + 1;
        end

        // ------------------------------------------------------------------
        // TEST 3: Skewed Hot-Spot Congestion Benchmark (Basic vs Adaptive)
        // ------------------------------------------------------------------
        reset_all();
        for (p = 0; p < 5; p = p + 1) begin
            b_q_head[p] = 0; b_q_tail[p] = 0;
            a_q_head[p] = 0; a_q_tail[p] = 0;
            seq_cnt[p]  = 8'd0;
        end
        b_sent = 0; b_recv = 0; b_lat_sum = 0; b_lat_max = 0; b_stalls = 0;
        a_sent = 0; a_recv = 0; a_lat_sum = 0; a_lat_max = 0; a_stalls = 0;

        sim_cycles = 400;

        for (i = 0; i < sim_cycles; i = i + 1) begin
            // Generate skewed bursty traffic during cycles 0..249, drain 250..399
            if (i < 250) begin
                // Port 0 (North): heavy bursts -> East(2,1) & Local(1,1)
                if ((i % 35) < 18 || ($urandom(seed) % 100) < 40) begin
                    tgt_vc = ($urandom(seed) % 2);
                    if (($urandom(seed) % 10) < 7) begin tgt_x = 2'd2; tgt_y = 2'd1; end
                    else                           begin tgt_x = 2'd1; tgt_y = 2'd1; end
                    enqueue_both(P_N, tgt_vc, tgt_x, tgt_y, i);
                end
                // Port 3 (West): heavy -> East(2,1)
                if (($urandom(seed) % 100) < 55) begin
                    tgt_vc = ($urandom(seed) % 2);
                    enqueue_both(P_W, tgt_vc, 2'd2, 2'd1, i);
                end
                // Port 1 (South): moderate -> East(2,1) & North(1,2)
                if (($urandom(seed) % 100) < 35) begin
                    tgt_vc = ($urandom(seed) % 2);
                    if (($urandom(seed) % 10) < 6) begin tgt_x = 2'd2; tgt_y = 2'd1; end
                    else                           begin tgt_x = 2'd1; tgt_y = 2'd2; end
                    enqueue_both(P_S, tgt_vc, tgt_x, tgt_y, i);
                end
                // Port 4 (Local): steady -> East(2,1) & West(0,1)
                if (($urandom(seed) % 100) < 30) begin
                    tgt_vc = ($urandom(seed) % 2);
                    if (($urandom(seed) % 10) < 7) begin tgt_x = 2'd2; tgt_y = 2'd1; end
                    else                           begin tgt_x = 2'd0; tgt_y = 2'd1; end
                    enqueue_both(P_L, tgt_vc, tgt_x, tgt_y, i);
                end
                // Port 2 (East): light -> Local(1,1)
                if (($urandom(seed) % 100) < 20) begin
                    tgt_vc = ($urandom(seed) % 2);
                    enqueue_both(P_E, tgt_vc, 2'd1, 2'd1, i);
                end
            end

            // Drive inputs & downstream backpressure on negedge clk
            @(negedge clk);
            if (i >= 40 && i < 220 && (i % 8) < 2)
                out_ready[P_E*2 + 0] = 1'b0;
            else
                out_ready[P_E*2 + 0] = 1'b1;

            b_in_valid = 5'b0;
            a_in_valid = 5'b0;
            for (p = 0; p < 5; p = p + 1) begin
                if (b_q_head[p] != b_q_tail[p]) begin
                    if (b_in_ready[p*2 + b_src_vc[p][b_q_head[p]]]) begin
                        b_in_valid[p] = 1'b1;
                        b_in_vc[p]    = b_src_vc[p][b_q_head[p]];
                        b_in_flit[p*FLIT_W +: FLIT_W] = b_src_flit[p][b_q_head[p]];
                    end else begin
                        b_stalls = b_stalls + 1;
                    end
                end
                if (a_q_head[p] != a_q_tail[p]) begin
                    if (a_in_ready[p*2 + a_src_vc[p][a_q_head[p]]]) begin
                        a_in_valid[p] = 1'b1;
                        a_in_vc[p]    = a_src_vc[p][a_q_head[p]];
                        a_in_flit[p*FLIT_W +: FLIT_W] = a_src_flit[p][a_q_head[p]];
                    end else begin
                        a_stalls = a_stalls + 1;
                    end
                end
            end

            // Wait for combinational crossbar to settle, then record handshakes right before posedge clk
            #1;
            for (p = 0; p < 5; p = p + 1) begin
                if (b_in_valid[p]) begin
                    b_q_head[p] = (b_q_head[p] + 1) % QSIZE;
                    b_sent = b_sent + 1;
                end
                if (a_in_valid[p]) begin
                    a_q_head[p] = (a_q_head[p] + 1) % QSIZE;
                    a_sent = a_sent + 1;
                end

                if (b_out_valid[p] && out_ready[p*2 + b_out_vc[p]]) begin
                    src_p   = b_out_flit[p*FLIT_W + 8 +: 3];
                    rx_sid  = b_out_flit[p*FLIT_W +: 8];
                    lat_val = i - gen_time_b[src_p][rx_sid] + 1;
                    b_recv  = b_recv + 1;
                    b_lat_sum = b_lat_sum + lat_val;
                    if (lat_val > b_lat_max) b_lat_max = lat_val;
                end
                if (a_out_valid[p] && out_ready[p*2 + a_out_vc[p]]) begin
                    src_p   = a_out_flit[p*FLIT_W + 8 +: 3];
                    rx_sid  = a_out_flit[p*FLIT_W +: 8];
                    lat_val = i - gen_time_a[src_p][rx_sid] + 1;
                    a_recv  = a_recv + 1;
                    a_lat_sum = a_lat_sum + lat_val;
                    if (lat_val > a_lat_max) a_lat_max = lat_val;
                end
            end

            @(posedge clk);
        end

        if (b_sent != b_recv || a_sent != a_recv) begin
            $display("FAIL [Packet Conservation] Basic: %0d/%0d, Adaptive: %0d/%0d",
                     b_recv, b_sent, a_recv, a_sent);
            errors = errors + 1;
        end else begin
            $display("[PASS] Test 3: Lossless delivery verified (%0d packets each)", b_recv);
        end

        $display("------------------------------------------------------------");
        $display("PERFORMANCE COMPARISON (400-cycle skewed traffic benchmark)");
        $display("------------------------------------------------------------");
        $display("Metric                  | Basic RR   | Adaptive");
        $display("------------------------+------------+------------");
        $display("Packets Delivered       | %10d | %10d", b_recv, a_recv);
        $display("Avg Latency (cycles)    | %10.2f | %10.2f", (1.0*b_lat_sum)/b_recv, (1.0*a_lat_sum)/a_recv);
        $display("Max Latency (cycles)    | %10d | %10d", b_lat_max, a_lat_max);
        $display("Throughput (flits/cyc)  | %10.3f | %10.3f", (1.0*b_recv)/sim_cycles, (1.0*a_recv)/sim_cycles);
        $display("Input Stall Cycles      | %10d | %10d", b_stalls, a_stalls);
        $display("------------------------------------------------------------");

        fd = $fopen("sim/perf_results.csv", "w");
        if (fd != 0) begin
            $fwrite(fd, "mode,packets,avg_latency,max_latency,throughput,stall_cycles\n");
            $fwrite(fd, "basic_rr,%0d,%.4f,%0d,%.4f,%0d\n",
                    b_recv, (1.0*b_lat_sum)/b_recv, b_lat_max, (1.0*b_recv)/sim_cycles, b_stalls);
            $fwrite(fd, "adaptive,%0d,%.4f,%0d,%.4f,%0d\n",
                    a_recv, (1.0*a_lat_sum)/a_recv, a_lat_max, (1.0*a_recv)/sim_cycles, a_stalls);
            $fclose(fd);
        end

        if (errors == 0) begin
            $display("ALL TESTS PASSED (0 errors)");
        end else begin
            $display("TESTS FAILED (%0d errors)", errors);
        end

        $finish;
    end

endmodule
