`timescale 1ns / 1ps

import axi_vip_pkg::*;
import design_1_axi_vip_0_0_pkg::*;

module game_ip_vip_tb();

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

    always #5ns aclk = ~aclk;

    design_1_wrapper DUT (
        .aclk_0    (aclk),
        .aresetn_0 (aresetn),
        .btn_i_0   (btn_i),
        .led_o_0   (led_o),
        .rgb_o_0   (rgb_o),
        .irq_o_0   (irq_o)
    );

    design_1_axi_vip_0_0_mst_t master_agent;

    task automatic axi_write(input xil_axi_ulong addr, input bit [31:0] data);
        begin
            master_agent.AXI4LITE_WRITE_BURST(addr, prot, data, resp);
            if (resp != XIL_AXI_RESP_OKAY) $fatal(1, "AXI WRITE loi tai 0x%08h: %s", addr, resp.name());
        end
    endtask

    task automatic axi_read(input xil_axi_ulong addr, output bit [31:0] data);
        begin
            master_agent.AXI4LITE_READ_BURST(addr, prot, data, resp);
            if (resp != XIL_AXI_RESP_OKAY) $fatal(1, "AXI READ loi tai 0x%08h: %s", addr, resp.name());
        end
    endtask

    task automatic press_hw_btn(input bit [1:0] color);
        bit [3:0] mask;
        begin
            mask  = 4'b0001 << color;
            btn_i = mask;
            #600ns;
            btn_i = 4'b0000;
            #600ns;
        end
    endtask

    initial begin
        bit [31:0] rdata;
        bit [31:0] cfg_val;
        bit [1:0]  seq [0:3];
        int        r, s, cnt;
        bit        prev_act;

        master_agent = new("master vip agent", DUT.design_1_i.axi_vip_0.inst.IF);
        master_agent.set_agent_tag("Master VIP");
        master_agent.set_verbosity(0);
        master_agent.start_master();

        aresetn = 1'b0;
        #60ns;
        aresetn = 1'b1;
        #40ns;

        // TEST 1: Ghi & doc REG_CONFIG, REG_SEED
        $display("=== [TEST 1] GHI & DOC THANH GHI CAU HINH ===");
        cfg_val = 32'h0030_0502; // GAP=3, SHOW=5, MAX_ROUND=2
        axi_write(REG_CONFIG, cfg_val);
        axi_write(REG_SEED,   32'h0000BEEF);

        axi_read(REG_CONFIG, rdata);
        if (rdata !== cfg_val) begin
            $display("ERROR: REG_CONFIG doc ve 0x%08h (mong doi 0x%08h)", rdata, cfg_val);
            $fatal(1);
        end

        axi_read(REG_SEED, rdata);
        if (rdata !== 32'h0000BEEF) begin
            $display("ERROR: REG_SEED doc ve 0x%08h (mong doi 0x0000BEEF)", rdata);
            $fatal(1);
        end
        $display(">>> [TEST 1] PASS: REG_CONFIG & REG_SEED khop 100%%!");

        // TEST 2: Choi thang 2 vong (Vong 1 nut cung, Vong 2 AXI)
        $display("=== [TEST 2] CHOI THANG 2 VONG QUA AXI VIP ===");
        axi_write(REG_CTRL, 32'h0000_0005);

        for (r = 1; r <= 2; r++) begin
            cnt      = 0;
            prev_act = 1'b0;

            forever begin
                axi_read(REG_STATUS, rdata);
                if (rdata[10] && !prev_act) begin
                    seq[cnt] = rdata[13:12];
                    $display("  [Vong %0d] IP phat buoc %0d: mau = %0d | rgb_o = 12'h%03h | led_o = 4'b%04b",
                             r, cnt + 1, seq[cnt], rgb_o, led_o);
                    cnt++;
                end
                prev_act = rdata[10];
                if (rdata[6]) break;
                #50ns;
            end

            for (s = 0; s < r; s++) begin
                forever begin
                    axi_read(REG_STATUS, rdata);
                    if (rdata[6]) break;
                    #20ns;
                end

                if (r == 1) begin
                    $display("  [Vong 1] Bam nut cung BTN%0d...", seq[s]);
                    press_hw_btn(seq[s]);
                end else begin
                    $display("  [Vong 2] Ghi AXI REG_SW_INPUT mau %0d...", seq[s]);
                    axi_write(REG_SW_INPUT, {30'd0, seq[s]});
                end
            end
        end

        #100ns;
        axi_read(REG_STATUS, rdata);
        if (!rdata[7] || rdata[8] || !irq_o) begin
            $display("ERROR: TEST 2 THAT BAI! REG_STATUS = 0x%08h, irq_o = %0b (mong doi WIN=1, FAIL=0, irq_o=1)", rdata, irq_o);
            $fatal(1);
        end
        axi_read(REG_PROGRESS, rdata);
        if (rdata[21:16] !== 6'd2) begin
            $display("ERROR: TEST 2 THAT BAI! SCORE = %0d (mong doi 2)", rdata[21:16]);
            $fatal(1);
        end
        $display(">>> [VIP TEST 2] PASS: WIN = 1, SCORE = 2, led_o = 4'b%04b, irq_o = %0b!", led_o, irq_o);

        // TEST 3: Nhap sai mau -> kiem tra FAIL
        $display("=== [TEST 3] CO TINH NHAP SAI MAU -> KIEM TRA FAIL ===");
        axi_write(REG_CTRL, 32'h0000_0001);

        prev_act = 1'b0;
        forever begin
            axi_read(REG_STATUS, rdata);
            if (rdata[10] && !prev_act) begin
                seq[0] = rdata[13:12];
            end
            prev_act = rdata[10];
            if (rdata[6]) break;
            #50ns;
        end

        axi_write(REG_SW_INPUT, {30'd0, ~seq[0]});
        #100ns;

        axi_read(REG_STATUS, rdata);
        if (!rdata[8] || rdata[7] || !irq_o) begin
            $display("ERROR: TEST 3 THAT BAI! REG_STATUS = 0x%08h, irq_o = %0b (mong doi FAIL=1, WIN=0, irq_o=1)", rdata, irq_o);
            $fatal(1);
        end
        $display(">>> [TEST 3] PASS: FAIL = 1, led_o = 4'b%04b, irq_o = %0b!", led_o, irq_o);

        $display("=========================================================");
        $display("   IP PASS 100%%!");
        $display("=========================================================");
        #200ns;
        $finish;
    end

endmodule
