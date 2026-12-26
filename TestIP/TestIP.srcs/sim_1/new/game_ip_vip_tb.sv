`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// File   : game_ip_vip_tb.sv
// De 72  : Testbench SystemVerilog su dung Xilinx AXI Verification IP (axi_vip_0)
//          kiem tra Custom AXI4-Lite IP game_ip_0 trong Block Design design_1.
//////////////////////////////////////////////////////////////////////////////////

import axi_vip_pkg::*;
import design_1_axi_vip_0_0_pkg::*;

module game_ip_vip_tb();

    // Base Address cua game_ip_0 trong Address Editor (0x44A0_0000)
    localparam xil_axi_ulong BASE_ADDR    = 32'h44A0_0000;
    localparam xil_axi_ulong REG_CTRL     = BASE_ADDR + 32'h00;
    localparam xil_axi_ulong REG_CONFIG   = BASE_ADDR + 32'h04;
    localparam xil_axi_ulong REG_SEED     = BASE_ADDR + 32'h08;
    localparam xil_axi_ulong REG_SW_INPUT = BASE_ADDR + 32'h0C;
    localparam xil_axi_ulong REG_STATUS   = BASE_ADDR + 32'h10;
    localparam xil_axi_ulong REG_PROGRESS = BASE_ADDR + 32'h14;

    bit          aclk    = 1'b0;
    bit          aresetn = 1'b0;
    bit  [3:0]   btn_i   = 4'b0000;
    wire [3:0]   led_o;
    wire [11:0]  rgb_o;
    wire         irq_o;

    xil_axi_prot_t prot = 0;
    xil_axi_resp_t resp;

    // Xung clock 100 MHz (chu ky 10 ns)
    always #5ns aclk = ~aclk;

    // Ket noi Block Design Wrapper (design_1_wrapper)
    design_1_wrapper DUT (
        .aclk_0    (aclk),
        .aresetn_0 (aresetn),
        .btn_i_0   (btn_i),
        .led_o_0   (led_o),
        .rgb_o_0   (rgb_o),
        .irq_o_0   (irq_o)
    );

    // Master Agent cua AXI VIP
    design_1_axi_vip_0_0_mst_t master_agent;

    // Task gia lap nhan nut cung tren kit (G_CLKS_PER_MS=10, G_DEBOUNCE_MS=3)
    task automatic press_hw_btn(input bit [1:0] color);
        bit [3:0] mask;
        begin
            mask  = 4'b0001 << color;
            btn_i = mask;
            #600ns;           // Giu nut > 3 * 100ns chong doi
            btn_i = 4'b0000;
            #600ns;           // Nha nut on dinh
        end
    endtask

    initial begin
        bit [31:0] rdata;
        bit [31:0] cfg_val;
        bit [1:0]  seq [0:3];
        int        r, s, cnt;
        bit        prev_act;

        // 1. Khoi tao AXI VIP Master Agent
        master_agent = new("master vip agent", DUT.design_1_i.axi_vip_0.inst.IF);
        master_agent.set_agent_tag("Master VIP");
        master_agent.set_verbosity(0);
        master_agent.start_master();

        // 2. Reset he thong
        aresetn = 1'b0;
        #60ns;
        aresetn = 1'b1;
        #40ns;

        // =====================================================================
        // TEST 1: Ghi & Doc kiem tra thanh ghi REG_CONFIG (0x04) & REG_SEED (0x08)
        // =====================================================================
        $display("=== [VIP TEST 1] GHI & DOC THANH GHI CAU HINH ===");
        // GAP_MS = 3 ([31:20]), SHOW_MS = 5 ([19:8]), MAX_ROUND = 2 ([5:0])
        cfg_val = 32'h0030_0502;
        master_agent.AXI4LITE_WRITE_BURST(REG_CONFIG, prot, cfg_val,     resp);
        master_agent.AXI4LITE_WRITE_BURST(REG_SEED,   prot, 32'h0000BEEF, resp);

        master_agent.AXI4LITE_READ_BURST(REG_CONFIG, prot, rdata, resp);
        if (rdata !== cfg_val) begin
            $display("ERROR: REG_CONFIG doc ve 0x%08h (mong doi 0x%08h)", rdata, cfg_val);
            $fatal(1);
        end

        master_agent.AXI4LITE_READ_BURST(REG_SEED, prot, rdata, resp);
        if (rdata !== 32'h0000BEEF) begin
            $display("ERROR: REG_SEED doc ve 0x%08h (mong doi 0x0000BEEF)", rdata);
            $fatal(1);
        end
        $display(">>> [VIP TEST 1] PASS: REG_CONFIG & REG_SEED khop 100%%!");

        // =====================================================================
        // TEST 2: Khoi dong & choi THANG 2 vong (Vong 1 nut cung, Vong 2 AXI)
        // =====================================================================
        $display("=== [VIP TEST 2] CHOI THANG 2 VONG QUA AXI VIP ===");
        // REG_CTRL = 0x05 (SEED_LOAD | START)
        master_agent.AXI4LITE_WRITE_BURST(REG_CTRL, prot, 32'h0000_0005, resp);

        for (r = 1; r <= 2; r++) begin
            cnt      = 0;
            prev_act = 1'b0;

            // Poll REG_STATUS de bat chuoi mau IP dang phat cho toi khi WAIT_INPUT (bit 6) = 1
            forever begin
                master_agent.AXI4LITE_READ_BURST(REG_STATUS, prot, rdata, resp);
                if (rdata[10] && !prev_act) begin
                    seq[cnt] = rdata[13:12];
                    $display("  [Vong %0d] IP phat buoc %0d: mau = %0d | rgb_o = 12'h%03h | led_o = 4'b%04b",
                             r, cnt + 1, seq[cnt], rgb_o, led_o);
                    cnt++;
                end
                prev_act = rdata[10];
                if (rdata[6]) break; // WAIT_INPUT = 1
                #50ns;
            end

            // Nhap lai dung chuoi mau vua quan sat
            for (s = 0; s < r; s++) begin
                // Doi co WAIT_INPUT = 1
                forever begin
                    master_agent.AXI4LITE_READ_BURST(REG_STATUS, prot, rdata, resp);
                    if (rdata[6]) break;
                    #20ns;
                end

                if (r == 1) begin
                    $display("  [Vong 1] Bam nut cung BTN%0d...", seq[s]);
                    press_hw_btn(seq[s]);
                end else begin
                    $display("  [Vong 2] Ghi AXI REG_SW_INPUT mau %0d...", seq[s]);
                    master_agent.AXI4LITE_WRITE_BURST(REG_SW_INPUT, prot, {30'd0, seq[s]}, resp);
                end
            end
        end

        #100ns;
        master_agent.AXI4LITE_READ_BURST(REG_STATUS,   prot, rdata, resp);
        if (!rdata[7] || rdata[8]) begin
            $display("ERROR: TEST 2 THAT BAI! REG_STATUS = 0x%08h (mong doi WIN=1, FAIL=0)", rdata);
            $fatal(1);
        end
        master_agent.AXI4LITE_READ_BURST(REG_PROGRESS, prot, rdata, resp);
        if (rdata[21:16] !== 6'd2) begin
            $display("ERROR: TEST 2 THAT BAI! SCORE = %0d (mong doi 2)", rdata[21:16]);
            $fatal(1);
        end
        $display(">>> [VIP TEST 2] PASS: WIN = 1, SCORE = 2, led_o = 4'b%04b, irq_o = %0b!", led_o, irq_o);

        // =====================================================================
        // TEST 3: Van moi & co tinh ghi sai mau -> Kiem tra co FAIL = 1
        // =====================================================================
        $display("=== [VIP TEST 3] CO TINH NHAP SAI MAU -> KIEM TRA FAIL ===");
        master_agent.AXI4LITE_WRITE_BURST(REG_CTRL, prot, 32'h0000_0001, resp); // START = 1

        prev_act = 1'b0;
        forever begin
            master_agent.AXI4LITE_READ_BURST(REG_STATUS, prot, rdata, resp);
            if (rdata[10] && !prev_act) begin
                seq[0] = rdata[13:12];
            end
            prev_act = rdata[10];
            if (rdata[6]) break;
            #50ns;
        end

        // Dao bit de gui mau chac chan SAI
        master_agent.AXI4LITE_WRITE_BURST(REG_SW_INPUT, prot, {30'd0, ~seq[0]}, resp);
        #100ns;

        master_agent.AXI4LITE_READ_BURST(REG_STATUS, prot, rdata, resp);
        if (!rdata[8] || rdata[7]) begin
            $display("ERROR: TEST 3 THAT BAI! REG_STATUS = 0x%08h (mong doi FAIL=1, WIN=0)", rdata);
            $fatal(1);
        end
        $display(">>> [VIP TEST 3] PASS: FAIL = 1, led_o = 4'b%04b (LED don tat khi sai)!", led_o);

        $display("=========================================================");
        $display("   TAT CA BAI KIEM TRA AXI VIP TESTBENCH PASS 100%%!");
        $display("=========================================================");
        #200ns;
        $finish;
    end

endmodule
