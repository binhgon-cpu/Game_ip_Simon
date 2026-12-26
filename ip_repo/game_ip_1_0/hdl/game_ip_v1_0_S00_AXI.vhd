-- =============================================================================
-- File   : game_ip_v1_0_S00_AXI.vhd
-- De 72  : game_ip - Giao tiep AXI4-Lite Slave boc loi RTL game_core
-- Ban do thanh ghi (6 thanh ghi 32-bit, C_S_AXI_ADDR_WIDTH = 5):
--   0x00 REG_CTRL     (W/R): [0]=START, [1]=SOFT_RST, [2]=SEED_LOAD, [3]=IRQ_CLR (tu xoa)
--   0x04 REG_CONFIG   (R/W): [5:0]=MAX_ROUND, [19:8]=SHOW_MS, [31:20]=GAP_MS
--   0x08 REG_SEED     (R/W): [15:0]=SEED (khoi tao 0xACE1)
--   0x0C REG_SW_INPUT (W/R): Ghi [1:0]=mau nhap tu phan mem; Doc [1:0]=last_in, [3:2]=expected
--   0x10 REG_STATUS   (R)  : [3:0]=STATE, [4]=BUSY, [5]=SHOWING, [6]=WAIT_INPUT,
--                            [7]=WIN, [8]=FAIL, [9]=IRQ_PEND, [10]=ACT_VALID,
--                            [13:12]=ACT_COLOR, [19:16]=BTN_DEB
--   0x14 REG_PROGRESS (R)  : [5:0]=ROUND, [13:8]=STEP_IDX, [21:16]=SCORE
-- =============================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity game_ip_v1_0_S00_AXI is
    generic (
        G_CLKS_PER_MS      : positive := 100_000;
        G_DEBOUNCE_MS      : positive := 15;
        G_MAX_SEQ_LEN      : positive := 16;
        G_DEFAULT_SHOW_MS  : positive := 500;
        G_DEFAULT_GAP_MS   : positive := 200;
        G_BTN_ACTIVE_LOW   : boolean  := false;

        C_S_AXI_DATA_WIDTH : integer  := 32;
        C_S_AXI_ADDR_WIDTH : integer  := 5
    );
    port (
        -- Cong ngoai vi cua game_ip tren kit Arty A7-35T
        btn_i         : in  std_logic_vector(3 downto 0);
        led_o         : out std_logic_vector(3 downto 0);
        rgb_o         : out std_logic_vector(11 downto 0);
        irq_o         : out std_logic;

        -- Giao dien chuan AXI4-Lite Slave
        S_AXI_ACLK    : in  std_logic;
        S_AXI_ARESETN : in  std_logic;
        S_AXI_AWADDR  : in  std_logic_vector(C_S_AXI_ADDR_WIDTH - 1 downto 0);
        S_AXI_AWPROT  : in  std_logic_vector(2 downto 0);
        S_AXI_AWVALID : in  std_logic;
        S_AXI_AWREADY : out std_logic;
        S_AXI_WDATA   : in  std_logic_vector(C_S_AXI_DATA_WIDTH - 1 downto 0);
        S_AXI_WSTRB   : in  std_logic_vector((C_S_AXI_DATA_WIDTH / 8) - 1 downto 0);
        S_AXI_WVALID  : in  std_logic;
        S_AXI_WREADY  : out std_logic;
        S_AXI_BRESP   : out std_logic_vector(1 downto 0);
        S_AXI_BVALID  : out std_logic;
        S_AXI_BREADY  : in  std_logic;
        S_AXI_ARADDR  : in  std_logic_vector(C_S_AXI_ADDR_WIDTH - 1 downto 0);
        S_AXI_ARPROT  : in  std_logic_vector(2 downto 0);
        S_AXI_ARVALID : in  std_logic;
        S_AXI_ARREADY : out std_logic;
        S_AXI_RDATA   : out std_logic_vector(C_S_AXI_DATA_WIDTH - 1 downto 0);
        S_AXI_RRESP   : out std_logic_vector(1 downto 0);
        S_AXI_RVALID  : out std_logic;
        S_AXI_RREADY  : in  std_logic
    );
end entity game_ip_v1_0_S00_AXI;

architecture arch_imp of game_ip_v1_0_S00_AXI is

    component game_core is
        generic (
            G_CLKS_PER_MS     : positive := 100_000;
            G_DEBOUNCE_MS     : positive := 15;
            G_MAX_SEQ_LEN     : positive := 16;
            G_DEFAULT_SHOW_MS : positive := 500;
            G_DEFAULT_GAP_MS  : positive := 200;
            G_BTN_ACTIVE_LOW  : boolean  := false;
            G_OK_FLASH_MS     : positive := 250;
            G_ROUND_DELAY_MS  : positive := 1500
        );
        port (
            clk              : in  std_logic;
            rst_n            : in  std_logic;
            start_i          : in  std_logic;
            soft_rst_i       : in  std_logic;
            seed_load_i      : in  std_logic;
            seed_i           : in  std_logic_vector(15 downto 0);
            max_round_i      : in  std_logic_vector(5 downto 0);
            show_ms_i        : in  std_logic_vector(15 downto 0);
            gap_ms_i         : in  std_logic_vector(15 downto 0);
            btn_i            : in  std_logic_vector(3 downto 0);
            sw_input_valid_i : in  std_logic;
            sw_input_color_i : in  std_logic_vector(1 downto 0);
            led_o            : out std_logic_vector(3 downto 0);
            rgb_o            : out std_logic_vector(11 downto 0);
            active_color_o   : out std_logic_vector(1 downto 0);
            active_valid_o   : out std_logic;
            btn_deb_o        : out std_logic_vector(3 downto 0);
            state_o          : out std_logic_vector(3 downto 0);
            busy_o           : out std_logic;
            showing_o        : out std_logic;
            wait_input_o     : out std_logic;
            win_o            : out std_logic;
            fail_o           : out std_logic;
            round_o          : out std_logic_vector(5 downto 0);
            step_idx_o       : out std_logic_vector(5 downto 0);
            score_o          : out std_logic_vector(5 downto 0);
            expected_color_o : out std_logic_vector(1 downto 0);
            last_in_color_o  : out std_logic_vector(1 downto 0);
            irq_event_o      : out std_logic
        );
    end component game_core;

    -- Tin hieu noi bo AXI4-Lite
    signal axi_awaddr  : std_logic_vector(C_S_AXI_ADDR_WIDTH - 1 downto 0) := (others => '0');
    signal axi_awready : std_logic := '0';
    signal axi_wready  : std_logic := '0';
    signal axi_bresp   : std_logic_vector(1 downto 0) := (others => '0');
    signal axi_bvalid  : std_logic := '0';
    signal axi_araddr  : std_logic_vector(C_S_AXI_ADDR_WIDTH - 1 downto 0) := (others => '0');
    signal axi_arready : std_logic := '0';
    signal axi_rdata   : std_logic_vector(C_S_AXI_DATA_WIDTH - 1 downto 0) := (others => '0');
    signal axi_rresp   : std_logic_vector(1 downto 0) := (others => '0');
    signal axi_rvalid  : std_logic := '0';

    constant ADDR_LSB          : integer := (C_S_AXI_DATA_WIDTH / 32) + 1; -- = 2
    constant OPT_MEM_ADDR_BITS : integer := 2;                             -- 3 bit dia chi thanh ghi (0..7)

    signal slv_reg_rden : std_logic;
    signal slv_reg_wren : std_logic;
    signal reg_data_out : std_logic_vector(C_S_AXI_DATA_WIDTH - 1 downto 0);
    signal aw_en        : std_logic := '1';

    -- Thanh ghi cau hinh luu tru
    signal slv_reg_config    : std_logic_vector(31 downto 0) := (others => '0');
    signal slv_reg_seed      : std_logic_vector(31 downto 0) := x"0000ACE1";

    -- Xung dieu khien tu xoa 1 chu ky
    signal ctrl_start_pulse  : std_logic := '0';
    signal ctrl_rst_pulse    : std_logic := '0';
    signal ctrl_seed_pulse   : std_logic := '0';
    signal ctrl_irq_clr      : std_logic := '0';
    signal sw_in_valid_pulse : std_logic := '0';
    signal sw_in_color_reg   : std_logic_vector(1 downto 0) := "00";

    -- Tin hieu ket noi voi loi game_core
    signal core_show_ms      : std_logic_vector(15 downto 0);
    signal core_gap_ms       : std_logic_vector(15 downto 0);
    signal core_act_color    : std_logic_vector(1 downto 0);
    signal core_act_valid    : std_logic;
    signal core_btn_deb      : std_logic_vector(3 downto 0);
    signal core_state        : std_logic_vector(3 downto 0);
    signal core_busy         : std_logic;
    signal core_showing      : std_logic;
    signal core_wait_input   : std_logic;
    signal core_win          : std_logic;
    signal core_fail         : std_logic;
    signal core_round        : std_logic_vector(5 downto 0);
    signal core_step_idx     : std_logic_vector(5 downto 0);
    signal core_score        : std_logic_vector(5 downto 0);
    signal core_exp_color    : std_logic_vector(1 downto 0);
    signal core_last_color   : std_logic_vector(1 downto 0);
    signal core_irq_event    : std_logic;

    signal irq_pending_reg   : std_logic := '0';
    signal status_word       : std_logic_vector(31 downto 0);
    signal progress_word     : std_logic_vector(31 downto 0);

begin

    S_AXI_AWREADY <= axi_awready;
    S_AXI_WREADY  <= axi_wready;
    S_AXI_BRESP   <= axi_bresp;
    S_AXI_BVALID  <= axi_bvalid;
    S_AXI_ARREADY <= axi_arready;
    S_AXI_RDATA   <= axi_rdata;
    S_AXI_RRESP   <= axi_rresp;
    S_AXI_RVALID  <= axi_rvalid;

    -- =========================================================================
    -- 1. Kenh Ghi Dia Chi & Du Lieu AXI4-Lite (AW, W, B)
    -- =========================================================================
    process(S_AXI_ACLK)
    begin
        if rising_edge(S_AXI_ACLK) then
            if S_AXI_ARESETN = '0' then
                axi_awready <= '0';
                aw_en       <= '1';
                axi_awaddr  <= (others => '0');
                axi_wready  <= '0';
            else
                if (axi_awready = '0' and S_AXI_AWVALID = '1' and S_AXI_WVALID = '1' and aw_en = '1') then
                    axi_awready <= '1';
                    axi_awaddr  <= S_AXI_AWADDR;
                    aw_en       <= '0';
                elsif (S_AXI_BREADY = '1' and axi_bvalid = '1') then
                    aw_en       <= '1';
                    axi_awready <= '0';
                else
                    axi_awready <= '0';
                end if;

                if (axi_wready = '0' and S_AXI_WVALID = '1' and S_AXI_AWVALID = '1' and aw_en = '1') then
                    axi_wready <= '1';
                else
                    axi_wready <= '0';
                end if;
            end if;
        end if;
    end process;

    slv_reg_wren <= axi_wready and S_AXI_WVALID and axi_awready and S_AXI_AWVALID;

    -- Ghi thanh ghi & tao xung dieu khien tu xoa 1 chu ky
    process(S_AXI_ACLK)
        variable loc_addr : std_logic_vector(OPT_MEM_ADDR_BITS downto 0);
    begin
        if rising_edge(S_AXI_ACLK) then
            if S_AXI_ARESETN = '0' then
                slv_reg_config    <= (others => '0');
                slv_reg_seed      <= x"0000ACE1";
                ctrl_start_pulse  <= '0';
                ctrl_rst_pulse    <= '0';
                ctrl_seed_pulse   <= '0';
                ctrl_irq_clr      <= '0';
                sw_in_valid_pulse <= '0';
                sw_in_color_reg   <= "00";
            else
                -- Mac dinh cac xung dieu khien tu xoa ve '0' sau 1 chu ky
                ctrl_start_pulse  <= '0';
                ctrl_rst_pulse    <= '0';
                ctrl_seed_pulse   <= '0';
                ctrl_irq_clr      <= '0';
                sw_in_valid_pulse <= '0';

                loc_addr := axi_awaddr(ADDR_LSB + OPT_MEM_ADDR_BITS downto ADDR_LSB);
                if slv_reg_wren = '1' then
                    case loc_addr is
                        -- 0x00: REG_CTRL
                        when "000" =>
                            if S_AXI_WSTRB(0) = '1' then
                                ctrl_start_pulse <= S_AXI_WDATA(0);
                                ctrl_rst_pulse   <= S_AXI_WDATA(1);
                                ctrl_seed_pulse  <= S_AXI_WDATA(2);
                                ctrl_irq_clr     <= S_AXI_WDATA(3);
                            end if;

                        -- 0x04: REG_CONFIG
                        when "001" =>
                            for byte_index in 0 to (C_S_AXI_DATA_WIDTH / 8 - 1) loop
                                if S_AXI_WSTRB(byte_index) = '1' then
                                    slv_reg_config(byte_index * 8 + 7 downto byte_index * 8) <=
                                        S_AXI_WDATA(byte_index * 8 + 7 downto byte_index * 8);
                                end if;
                            end loop;

                        -- 0x08: REG_SEED
                        when "010" =>
                            for byte_index in 0 to (C_S_AXI_DATA_WIDTH / 8 - 1) loop
                                if S_AXI_WSTRB(byte_index) = '1' then
                                    slv_reg_seed(byte_index * 8 + 7 downto byte_index * 8) <=
                                        S_AXI_WDATA(byte_index * 8 + 7 downto byte_index * 8);
                                end if;
                            end loop;

                        -- 0x0C: REG_SW_INPUT (Phan mem gui ma mau nguoi choi chon)
                        when "011" =>
                            if S_AXI_WSTRB(0) = '1' then
                                sw_in_color_reg   <= S_AXI_WDATA(1 downto 0);
                                sw_in_valid_pulse <= '1';
                            end if;

                        when others =>
                            null;
                    end case;
                end if;
            end if;
        end if;
    end process;

    -- Quan ly co chot ngat IRQ_PENDING
    process(S_AXI_ACLK)
    begin
        if rising_edge(S_AXI_ACLK) then
            if S_AXI_ARESETN = '0' then
                irq_pending_reg <= '0';
            elsif core_irq_event = '1' then
                irq_pending_reg <= '1';
            elsif (ctrl_irq_clr = '1' or ctrl_start_pulse = '1' or ctrl_rst_pulse = '1') then
                irq_pending_reg <= '0';
            end if;
        end if;
    end process;

    irq_o <= irq_pending_reg;

    -- Phan hoi kenh B (Write Response)
    process(S_AXI_ACLK)
    begin
        if rising_edge(S_AXI_ACLK) then
            if S_AXI_ARESETN = '0' then
                axi_bvalid <= '0';
                axi_bresp  <= "00";
            else
                if (axi_awready = '1' and S_AXI_AWVALID = '1' and axi_wready = '1' and S_AXI_WVALID = '1' and axi_bvalid = '0') then
                    axi_bvalid <= '1';
                    axi_bresp  <= "00";
                elsif (S_AXI_BREADY = '1' and axi_bvalid = '1') then
                    axi_bvalid <= '0';
                end if;
            end if;
        end if;
    end process;

    -- =========================================================================
    -- 2. Kenh Doc Dia Chi & Du Lieu AXI4-Lite (AR, R)
    -- =========================================================================
    process(S_AXI_ACLK)
    begin
        if rising_edge(S_AXI_ACLK) then
            if S_AXI_ARESETN = '0' then
                axi_arready <= '0';
                axi_araddr  <= (others => '1');
                axi_rvalid  <= '0';
                axi_rresp   <= "00";
            else
                if (axi_arready = '0' and S_AXI_ARVALID = '1') then
                    axi_arready <= '1';
                    axi_araddr  <= S_AXI_ARADDR;
                else
                    axi_arready <= '0';
                end if;

                if (axi_arready = '1' and S_AXI_ARVALID = '1' and axi_rvalid = '0') then
                    axi_rvalid <= '1';
                    axi_rresp  <= "00";
                elsif (axi_rvalid = '1' and S_AXI_RREADY = '1') then
                    axi_rvalid <= '0';
                end if;
            end if;
        end if;
    end process;

    -- Dong goi tu du lieu STATUS (0x10) va PROGRESS (0x14)
    status_word <= x"000"
                   & core_btn_deb          -- [19:16]: 4 nut BTN3..BTN0 da chong doi
                   & "00"
                   & core_act_color        -- [13:12]: Ma mau dang hien thi
                   & '0'
                   & core_act_valid        -- [10]   : Dang bat sang mau o pha SHOW_ON
                   & irq_pending_reg       -- [9]    : Co su kien qua vong / thang / thua
                   & core_fail             -- [8]    : Thua cuoc
                   & core_win              -- [7]    : Thang cuoc
                   & core_wait_input       -- [6]    : Dang cho nguoi choi nhap
                   & core_showing          -- [5]    : Dang phat chuoi mau
                   & core_busy             -- [4]    : Dang trong van choi
                   & core_state;           -- [3:0]  : Ma trang thai FSM (0..8)

    progress_word <= "0000000000"
                     & core_score          -- [21:16]: Diem (so vong da vuot qua)
                     & "00"
                     & core_step_idx       -- [13:8] : Buoc hien tai trong vong
                     & "00"
                     & core_round;         -- [5:0]  : Vong hien tai

    slv_reg_rden <= axi_arready and S_AXI_ARVALID and (not axi_rvalid);

    process(axi_araddr, slv_reg_config, slv_reg_seed, core_exp_color, core_last_color, status_word, progress_word)
        variable loc_addr : std_logic_vector(OPT_MEM_ADDR_BITS downto 0);
    begin
        loc_addr := axi_araddr(ADDR_LSB + OPT_MEM_ADDR_BITS downto ADDR_LSB);
        case loc_addr is
            when "000"  => reg_data_out <= (others => '0'); -- REG_CTRL (cac bit xung tu xoa doc ve 0)
            when "001"  => reg_data_out <= slv_reg_config;  -- REG_CONFIG
            when "010"  => reg_data_out <= slv_reg_seed;    -- REG_SEED
            when "011"  => reg_data_out <= x"0000000" & core_exp_color & core_last_color; -- REG_SW_INPUT
            when "100"  => reg_data_out <= status_word;     -- REG_STATUS (0x10)
            when "101"  => reg_data_out <= progress_word;   -- REG_PROGRESS (0x14)
            when others => reg_data_out <= (others => '0');
        end case;
    end process;

    process(S_AXI_ACLK)
    begin
        if rising_edge(S_AXI_ACLK) then
            if S_AXI_ARESETN = '0' then
                axi_rdata <= (others => '0');
            elsif slv_reg_rden = '1' then
                axi_rdata <= reg_data_out;
            end if;
        end if;
    end process;

    -- =========================================================================
    -- 3. Ket noi loi RTL game_core
    -- =========================================================================
    core_show_ms <= "0000" & slv_reg_config(19 downto 8);
    core_gap_ms  <= "0000" & slv_reg_config(31 downto 20);

    u_game_core : game_core
        generic map (
            G_CLKS_PER_MS     => G_CLKS_PER_MS,
            G_DEBOUNCE_MS     => G_DEBOUNCE_MS,
            G_MAX_SEQ_LEN     => G_MAX_SEQ_LEN,
            G_DEFAULT_SHOW_MS => G_DEFAULT_SHOW_MS,
            G_DEFAULT_GAP_MS  => G_DEFAULT_GAP_MS,
            G_BTN_ACTIVE_LOW  => G_BTN_ACTIVE_LOW
        )
        port map (
            clk              => S_AXI_ACLK,
            rst_n            => S_AXI_ARESETN,
            start_i          => ctrl_start_pulse,
            soft_rst_i       => ctrl_rst_pulse,
            seed_load_i      => ctrl_seed_pulse,
            seed_i           => slv_reg_seed(15 downto 0),
            max_round_i      => slv_reg_config(5 downto 0),
            show_ms_i        => core_show_ms,
            gap_ms_i         => core_gap_ms,
            btn_i            => btn_i,
            sw_input_valid_i => sw_in_valid_pulse,
            sw_input_color_i => sw_in_color_reg,
            led_o            => led_o,
            rgb_o            => rgb_o,
            active_color_o   => core_act_color,
            active_valid_o   => core_act_valid,
            btn_deb_o        => core_btn_deb,
            state_o          => core_state,
            busy_o           => core_busy,
            showing_o        => core_showing,
            wait_input_o     => core_wait_input,
            win_o            => core_win,
            fail_o           => core_fail,
            round_o          => core_round,
            step_idx_o       => core_step_idx,
            score_o          => core_score,
            expected_color_o => core_exp_color,
            last_in_color_o  => core_last_color,
            irq_event_o      => core_irq_event
        );

end architecture arch_imp;
