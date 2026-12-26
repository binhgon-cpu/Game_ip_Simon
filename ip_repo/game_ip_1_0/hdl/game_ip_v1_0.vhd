-- =============================================================================
-- File   : game_ip_v1_0.vhd
-- De 72  : game_ip - Top-level Custom AXI4-Lite Peripheral IP cho Vivado
-- =============================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity game_ip_v1_0 is
    generic (
        -- Tham so cau hinh loi game_core
        G_CLKS_PER_MS         : positive := 100_000;
        G_DEBOUNCE_MS         : positive := 15;
        G_MAX_SEQ_LEN         : positive := 16;
        G_DEFAULT_SHOW_MS     : positive := 500;
        G_DEFAULT_GAP_MS      : positive := 200;
        G_BTN_ACTIVE_LOW      : boolean  := false;

        -- Tham so giao dien AXI4-Lite Slave S00_AXI
        C_S00_AXI_DATA_WIDTH  : integer  := 32;
        C_S00_AXI_ADDR_WIDTH  : integer  := 5
    );
    port (
        -- Cong ngoai vi ket noi chan FPGA tren kit Arty A7-35T
        btn_i           : in  std_logic_vector(3 downto 0);
        led_o           : out std_logic_vector(3 downto 0);
        rgb_o           : out std_logic_vector(11 downto 0);
        irq_o           : out std_logic;

        -- Cong giao dien AXI4-Lite Slave S00_AXI
        s00_axi_aclk    : in  std_logic;
        s00_axi_aresetn : in  std_logic;
        s00_axi_awaddr  : in  std_logic_vector(C_S00_AXI_ADDR_WIDTH - 1 downto 0);
        s00_axi_awprot  : in  std_logic_vector(2 downto 0);
        s00_axi_awvalid : in  std_logic;
        s00_axi_awready : out std_logic;
        s00_axi_wdata   : in  std_logic_vector(C_S00_AXI_DATA_WIDTH - 1 downto 0);
        s00_axi_wstrb   : in  std_logic_vector((C_S00_AXI_DATA_WIDTH / 8) - 1 downto 0);
        s00_axi_wvalid  : in  std_logic;
        s00_axi_wready  : out std_logic;
        s00_axi_bresp   : out std_logic_vector(1 downto 0);
        s00_axi_bvalid  : out std_logic;
        s00_axi_bready  : in  std_logic;
        s00_axi_araddr  : in  std_logic_vector(C_S00_AXI_ADDR_WIDTH - 1 downto 0);
        s00_axi_arprot  : in  std_logic_vector(2 downto 0);
        s00_axi_arvalid : in  std_logic;
        s00_axi_arready : out std_logic;
        s00_axi_rdata   : out std_logic_vector(C_S00_AXI_DATA_WIDTH - 1 downto 0);
        s00_axi_rresp   : out std_logic_vector(1 downto 0);
        s00_axi_rvalid  : out std_logic;
        s00_axi_rready  : in  std_logic
    );
end entity game_ip_v1_0;

architecture arch_imp of game_ip_v1_0 is

    component game_ip_v1_0_S00_AXI is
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
            btn_i         : in  std_logic_vector(3 downto 0);
            led_o         : out std_logic_vector(3 downto 0);
            rgb_o         : out std_logic_vector(11 downto 0);
            irq_o         : out std_logic;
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
    end component game_ip_v1_0_S00_AXI;

begin

    u_game_ip_v1_0_S00_AXI : game_ip_v1_0_S00_AXI
        generic map (
            G_CLKS_PER_MS      => G_CLKS_PER_MS,
            G_DEBOUNCE_MS      => G_DEBOUNCE_MS,
            G_MAX_SEQ_LEN      => G_MAX_SEQ_LEN,
            G_DEFAULT_SHOW_MS  => G_DEFAULT_SHOW_MS,
            G_DEFAULT_GAP_MS   => G_DEFAULT_GAP_MS,
            G_BTN_ACTIVE_LOW   => G_BTN_ACTIVE_LOW,
            C_S_AXI_DATA_WIDTH => C_S00_AXI_DATA_WIDTH,
            C_S_AXI_ADDR_WIDTH => C_S00_AXI_ADDR_WIDTH
        )
        port map (
            btn_i         => btn_i,
            led_o         => led_o,
            rgb_o         => rgb_o,
            irq_o         => irq_o,
            S_AXI_ACLK    => s00_axi_aclk,
            S_AXI_ARESETN => s00_axi_aresetn,
            S_AXI_AWADDR  => s00_axi_awaddr,
            S_AXI_AWPROT  => s00_axi_awprot,
            S_AXI_AWVALID => s00_axi_awvalid,
            S_AXI_AWREADY => s00_axi_awready,
            S_AXI_WDATA   => s00_axi_wdata,
            S_AXI_WSTRB   => s00_axi_wstrb,
            S_AXI_WVALID  => s00_axi_wvalid,
            S_AXI_WREADY  => s00_axi_wready,
            S_AXI_BRESP   => s00_axi_bresp,
            S_AXI_BVALID  => s00_axi_bvalid,
            S_AXI_BREADY  => s00_axi_bready,
            S_AXI_ARADDR  => s00_axi_araddr,
            S_AXI_ARPROT  => s00_axi_arprot,
            S_AXI_ARVALID => s00_axi_arvalid,
            S_AXI_ARREADY => s00_axi_arready,
            S_AXI_RDATA   => s00_axi_rdata,
            S_AXI_RRESP   => s00_axi_rresp,
            S_AXI_RVALID  => s00_axi_rvalid,
            S_AXI_RREADY  => s00_axi_rready
        );

end architecture arch_imp;
