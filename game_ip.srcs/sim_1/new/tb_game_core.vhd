-- =============================================================================
-- File   : tb_game_core.vhd
-- Mo ta  : Testbench tu dong kiem tra loi VHDL game_core (Tro choi Simon)
-- =============================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_game_core is
end entity tb_game_core;

architecture sim of tb_game_core is

    constant C_CLK_PERIOD : time     := 10 ns;
    constant C_CLKS_MS    : positive := 10;
    constant C_DB_MS      : positive := 3;

    signal clk              : std_logic := '0';
    signal rst_n            : std_logic := '0';
    signal start_i          : std_logic := '0';
    signal soft_rst_i       : std_logic := '0';
    signal seed_load_i      : std_logic := '0';
    signal seed_i           : std_logic_vector(15 downto 0) := x"1234";
    signal max_round_i      : std_logic_vector(5 downto 0)  := std_logic_vector(to_unsigned(3, 6));
    signal show_ms_i        : std_logic_vector(15 downto 0) := std_logic_vector(to_unsigned(5, 16));
    signal gap_ms_i         : std_logic_vector(15 downto 0) := std_logic_vector(to_unsigned(3, 16));

    signal btn_i            : std_logic_vector(3 downto 0)  := "0000";
    signal sw_input_valid_i : std_logic := '0';
    signal sw_input_color_i : std_logic_vector(1 downto 0)  := "00";

    signal led_o            : std_logic_vector(3 downto 0);
    signal rgb_o            : std_logic_vector(11 downto 0);
    signal active_color_o   : std_logic_vector(1 downto 0);
    signal active_valid_o   : std_logic;
    signal btn_deb_o        : std_logic_vector(3 downto 0);
    signal state_o          : std_logic_vector(3 downto 0);
    signal busy_o           : std_logic;
    signal showing_o        : std_logic;
    signal wait_input_o     : std_logic;
    signal win_o            : std_logic;
    signal fail_o           : std_logic;
    signal round_o          : std_logic_vector(5 downto 0);
    signal step_idx_o       : std_logic_vector(5 downto 0);
    signal score_o          : std_logic_vector(5 downto 0);
    signal expected_color_o : std_logic_vector(1 downto 0);
    signal last_in_color_o  : std_logic_vector(1 downto 0);
    signal irq_event_o      : std_logic;

    type t_obs_arr is array (0 to 15) of std_logic_vector(1 downto 0);
    signal sim_done : boolean := false;

begin

    clk <= not clk after C_CLK_PERIOD / 2 when not sim_done else '0';

    dut : entity work.game_core
        generic map (
            G_CLKS_PER_MS     => C_CLKS_MS,
            G_DEBOUNCE_MS     => C_DB_MS,
            G_MAX_SEQ_LEN     => 16,
            G_DEFAULT_SHOW_MS => 5,
            G_DEFAULT_GAP_MS  => 3,
            G_BTN_ACTIVE_LOW  => false,
            G_OK_FLASH_MS     => 3,
            G_ROUND_DELAY_MS  => 15
        )
        port map (
            clk              => clk,
            rst_n            => rst_n,
            start_i          => start_i,
            soft_rst_i       => soft_rst_i,
            seed_load_i      => seed_load_i,
            seed_i           => seed_i,
            max_round_i      => max_round_i,
            show_ms_i        => show_ms_i,
            gap_ms_i         => gap_ms_i,
            btn_i            => btn_i,
            sw_input_valid_i => sw_input_valid_i,
            sw_input_color_i => sw_input_color_i,
            led_o            => led_o,
            rgb_o            => rgb_o,
            active_color_o   => active_color_o,
            active_valid_o   => active_valid_o,
            btn_deb_o        => btn_deb_o,
            state_o          => state_o,
            busy_o           => busy_o,
            showing_o        => showing_o,
            wait_input_o     => wait_input_o,
            win_o            => win_o,
            fail_o           => fail_o,
            round_o          => round_o,
            step_idx_o       => step_idx_o,
            score_o          => score_o,
            expected_color_o => expected_color_o,
            last_in_color_o  => last_in_color_o,
            irq_event_o      => irq_event_o
        );

    p_stim : process
        variable v_obs_seq : t_obs_arr := (others => "00");
        variable v_cnt     : integer;
        variable v_wrong   : std_logic_vector(1 downto 0);

        procedure press_hw_button(color : in std_logic_vector(1 downto 0)) is
            variable v_mask : std_logic_vector(3 downto 0);
        begin
            case color is
                when "00"   => v_mask := "0001";
                when "01"   => v_mask := "0010";
                when "10"   => v_mask := "0100";
                when others => v_mask := "1000";
            end case;

            btn_i <= v_mask;
            wait for 4 * C_CLK_PERIOD;
            btn_i <= "0000";
            wait for 4 * C_CLK_PERIOD;

            btn_i <= v_mask;
            wait for (C_DB_MS + 2) * C_CLKS_MS * C_CLK_PERIOD;

            btn_i <= "0000";
            wait for (C_DB_MS + 2) * C_CLKS_MS * C_CLK_PERIOD;
        end procedure press_hw_button;

    begin
        rst_n <= '0';
        wait for 5 * C_CLK_PERIOD;
        rst_n <= '1';
        wait until rising_edge(clk);

        seed_i      <= x"BEEF";
        seed_load_i <= '1';
        wait until rising_edge(clk);
        seed_load_i <= '0';
        wait until rising_edge(clk);

        report "=== BAT DAU KICH BAN 1: CHOI THANG 3 VONG ===";
        start_i <= '1';
        wait until rising_edge(clk);
        start_i <= '0';

        for r in 1 to 3 loop
            v_cnt := 0;
            while wait_input_o = '0' loop
                wait until rising_edge(clk);
                if active_valid_o = '1' then
                    v_obs_seq(v_cnt) := active_color_o;
                    case active_color_o is
                        when "00"   => assert led_o = "0000" and rgb_o(2 downto 0)   = "100" report "Sai RGB mau 0 (Do) hoac LED don chua tat!"   severity failure;
                        when "01"   => assert led_o = "0000" and rgb_o(5 downto 3)   = "010" report "Sai RGB mau 1 (La) hoac LED don chua tat!"   severity failure;
                        when "10"   => assert led_o = "0000" and rgb_o(8 downto 6)   = "001" report "Sai RGB mau 2 (Duong) hoac LED don chua tat!"severity failure;
                        when others => assert led_o = "0000" and rgb_o(11 downto 9)  = "110" report "Sai RGB mau 3 (Vang) hoac LED don chua tat!" severity failure;
                    end case;
                    v_cnt := v_cnt + 1;
                    wait until active_valid_o = '0';
                end if;
            end loop;

            assert v_cnt = r report "So buoc nhay LED khong khop so vong!" severity failure;

            for s in 0 to r - 1 loop
                if wait_input_o /= '1' then
                    wait until wait_input_o = '1';
                end if;
                press_hw_button(v_obs_seq(s));
            end loop;
        end loop;

        wait for 5 * C_CLK_PERIOD;
        assert win_o = '1' and fail_o = '0' and unsigned(score_o) = 3
            report "KICH BAN 1 THAT BAI!" severity failure;
        report ">>> KICH BAN 1 PASS: WIN = 1, SCORE = 3!";

        report "=== BAT DAU KICH BAN 2: CO TINH NHAP SAI MAU ===";
        start_i <= '1';
        wait until rising_edge(clk);
        start_i <= '0';

        wait until active_valid_o = '1';
        v_obs_seq(0) := active_color_o;
        wait until wait_input_o = '1';
        wait until rising_edge(clk);

        v_wrong := not v_obs_seq(0);
        sw_input_color_i <= v_wrong;
        sw_input_valid_i <= '1';
        wait until rising_edge(clk);
        sw_input_valid_i <= '0';

        wait for 5 * C_CLK_PERIOD;
        assert fail_o = '1' and win_o = '0' and unsigned(score_o) = 0
            report "KICH BAN 2 THAT BAI!" severity failure;
        report ">>> KICH BAN 2 PASS: FAIL = 1 khi nhap sai mau!";

        report "=== TAT CA TESTBENCH PASS 100% ===";
        sim_done <= true;
        wait;
    end process p_stim;

end architecture sim;
