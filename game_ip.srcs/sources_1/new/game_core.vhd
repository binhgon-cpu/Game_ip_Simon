-- game_core.vhd: Simon game RTL core (Arty A7-35T, 100 MHz)

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity game_core is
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

        led_o            : out std_logic_vector(3 downto 0);  -- LD4..LD7: bao chon dung
        rgb_o            : out std_logic_vector(11 downto 0); -- LD0..LD3: mau Simon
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
end entity game_core;

architecture rtl of game_core is

    type t_state is (
        S_IDLE,
        S_GEN,
        S_PRE_SHOW,
        S_SHOW_ON,
        S_SHOW_GAP,
        S_WAIT_INPUT,
        S_CHECK,
        S_WIN,
        S_FAIL
    );

    type t_seq_mem    is array (0 to G_MAX_SEQ_LEN - 1) of std_logic_vector(1 downto 0);
    type t_db_cnt_arr is array (0 to 3) of unsigned(15 downto 0);

    function f_lfsr_step(cur : std_logic_vector(15 downto 0)) return std_logic_vector is
        variable v_shifted : std_logic_vector(15 downto 0);
    begin
        v_shifted := '0' & cur(15 downto 1);
        if cur(0) = '1' then
            return v_shifted xor x"B400";
        else
            return v_shifted;
        end if;
    end function f_lfsr_step;

    function f_color_to_mask(color : std_logic_vector(1 downto 0))
        return std_logic_vector is
    begin
        case color is
            when "00"   => return "0001";
            when "01"   => return "0010";
            when "10"   => return "0100";
            when others => return "1000";
        end case;
    end function f_color_to_mask;

    -- LD0: Do (100), LD1: Xanh la (010), LD2: Xanh duong (001), LD3: Vang (110)
    function f_mask_to_rgb(mask4 : std_logic_vector(3 downto 0); pwm_on : std_logic)
        return std_logic_vector is
        variable v_rgb : std_logic_vector(11 downto 0) := (others => '0');
    begin
        if pwm_on = '1' then
            if mask4(0) = '1' then v_rgb(2 downto 0)  := "100"; end if;
            if mask4(1) = '1' then v_rgb(5 downto 3)  := "010"; end if;
            if mask4(2) = '1' then v_rgb(8 downto 6)  := "001"; end if;
            if mask4(3) = '1' then v_rgb(11 downto 9) := "110"; end if;
        end if;
        return v_rgb;
    end function f_mask_to_rgb;

    signal state              : t_state := S_IDLE;
    signal seq_mem            : t_seq_mem := (others => (others => '0'));

    signal eff_max_round      : unsigned(5 downto 0);
    signal eff_show_ms        : unsigned(15 downto 0);
    signal eff_gap_ms         : unsigned(15 downto 0);
    signal eff_pre_ms         : unsigned(15 downto 0);

    signal start_d            : std_logic := '0';
    signal seed_load_d        : std_logic := '0';
    signal start_pulse        : std_logic;
    signal seed_load_pulse    : std_logic;

    signal clk_cnt            : natural range 0 to G_CLKS_PER_MS - 1 := 0;
    signal tick_1ms           : std_logic := '0';
    signal pwm_cnt            : unsigned(11 downto 0) := (others => '0');
    signal rgb_pwm_en         : std_logic;

    signal btn_norm           : std_logic_vector(3 downto 0);
    signal btn_sync0          : std_logic_vector(3 downto 0) := (others => '0');
    signal btn_sync1          : std_logic_vector(3 downto 0) := (others => '0');
    signal btn_stable         : std_logic_vector(3 downto 0) := (others => '0');
    signal btn_stable_d       : std_logic_vector(3 downto 0) := (others => '0');
    signal db_cnt             : t_db_cnt_arr := (others => (others => '0'));
    signal btn_rise           : std_logic_vector(3 downto 0);

    signal hw_btn_any         : std_logic;
    signal hw_btn_multi       : std_logic;
    signal hw_btn_color       : std_logic_vector(1 downto 0);
    signal player_in_valid    : std_logic;
    signal player_in_err      : std_logic;
    signal player_in_color    : std_logic_vector(1 downto 0);

    signal lfsr_reg           : std_logic_vector(15 downto 0) := x"ACE1";
    signal rand_color         : std_logic_vector(1 downto 0);

    signal round_reg          : unsigned(5 downto 0)  := (others => '0');
    signal step_idx_reg       : unsigned(5 downto 0)  := (others => '0');
    signal score_reg          : unsigned(5 downto 0)  := (others => '0');
    signal ms_timer           : unsigned(15 downto 0) := (others => '0');
    signal win_reg            : std_logic := '0';
    signal fail_reg           : std_logic := '0';
    signal expected_color_reg : std_logic_vector(1 downto 0) := "00";
    signal last_in_color_reg  : std_logic_vector(1 downto 0) := "00";
    signal input_multi_err    : std_logic := '0';
    signal irq_event_reg      : std_logic := '0';

    signal safe_step_idx      : integer range 0 to G_MAX_SEQ_LEN - 1;
    signal cur_seq_color      : std_logic_vector(1 downto 0);
    signal led_mask           : std_logic_vector(3 downto 0);

    signal ok_mask            : std_logic_vector(3 downto 0) := (others => '0');
    signal ok_timer           : unsigned(15 downto 0) := (others => '0');

begin

    -- Khoi 1: Cau hinh, tick 1 ms & PWM RGB
    eff_max_round <= to_unsigned(G_MAX_SEQ_LEN, 6)
                     when (unsigned(max_round_i) = 0 or unsigned(max_round_i) > to_unsigned(G_MAX_SEQ_LEN, 6))
                     else unsigned(max_round_i);

    eff_show_ms   <= to_unsigned(G_DEFAULT_SHOW_MS, 16)
                     when (unsigned(show_ms_i) = 0)
                     else unsigned(show_ms_i);

    eff_gap_ms    <= to_unsigned(G_DEFAULT_GAP_MS, 16)
                     when (unsigned(gap_ms_i) = 0)
                     else unsigned(gap_ms_i);

    eff_pre_ms    <= eff_gap_ms when round_reg <= 1
                     else to_unsigned(G_ROUND_DELAY_MS, 16);

    p_ctrl_edge : process(clk, rst_n)
    begin
        if rst_n = '0' then
            start_d     <= '0';
            seed_load_d <= '0';
        elsif rising_edge(clk) then
            start_d     <= start_i;
            seed_load_d <= seed_load_i;
        end if;
    end process p_ctrl_edge;

    start_pulse     <= start_i     and (not start_d);
    seed_load_pulse <= seed_load_i and (not seed_load_d);

    p_tick_1ms : process(clk, rst_n)
    begin
        if rst_n = '0' then
            clk_cnt  <= 0;
            tick_1ms <= '0';
            pwm_cnt  <= (others => '0');
        elsif rising_edge(clk) then
            pwm_cnt <= pwm_cnt + 1;
            if clk_cnt = G_CLKS_PER_MS - 1 then
                clk_cnt  <= 0;
                tick_1ms <= '1';
            else
                clk_cnt  <= clk_cnt + 1;
                tick_1ms <= '0';
            end if;
        end if;
    end process p_tick_1ms;

    rgb_pwm_en <= '1' when (G_CLKS_PER_MS <= 100 or pwm_cnt(11 downto 9) = "000") else '0';

    -- Khoi 2: Dong bo & chong doi 4 nut nhan
    btn_norm <= (not btn_i) when G_BTN_ACTIVE_LOW else btn_i;

    p_button_debounce : process(clk, rst_n)
    begin
        if rst_n = '0' then
            btn_sync0    <= (others => '0');
            btn_sync1    <= (others => '0');
            btn_stable   <= (others => '0');
            btn_stable_d <= (others => '0');
            db_cnt       <= (others => (others => '0'));
        elsif rising_edge(clk) then
            btn_sync0    <= btn_norm;
            btn_sync1    <= btn_sync0;
            btn_stable_d <= btn_stable;

            for b in 0 to 3 loop
                if btn_sync1(b) = btn_stable(b) then
                    db_cnt(b) <= (others => '0');
                elsif tick_1ms = '1' then
                    if db_cnt(b) >= to_unsigned(G_DEBOUNCE_MS - 1, 16) then
                        btn_stable(b) <= btn_sync1(b);
                        db_cnt(b)     <= (others => '0');
                    else
                        db_cnt(b)     <= db_cnt(b) + 1;
                    end if;
                end if;
            end loop;
        end if;
    end process p_button_debounce;

    btn_rise <= btn_stable and (not btn_stable_d);

    p_btn_decode : process(btn_rise)
    begin
        hw_btn_any   <= '0';
        hw_btn_multi <= '0';
        hw_btn_color <= "00";

        case btn_rise is
            when "0000" => hw_btn_any <= '0';
            when "0001" => hw_btn_any <= '1'; hw_btn_color <= "00";
            when "0010" => hw_btn_any <= '1'; hw_btn_color <= "01";
            when "0100" => hw_btn_any <= '1'; hw_btn_color <= "10";
            when "1000" => hw_btn_any <= '1'; hw_btn_color <= "11";
            when others => hw_btn_any <= '1'; hw_btn_multi <= '1';
        end case;
    end process p_btn_decode;

    player_in_valid <= hw_btn_any or sw_input_valid_i;
    player_in_err   <= hw_btn_multi when hw_btn_any = '1' else '0';
    player_in_color <= hw_btn_color when hw_btn_any = '1' else sw_input_color_i;

    -- Khoi 3: Galois LFSR 16-bit
    rand_color <= lfsr_reg(1 downto 0);

    p_lfsr : process(clk, rst_n)
    begin
        if rst_n = '0' then
            lfsr_reg <= x"ACE1";
        elsif rising_edge(clk) then
            if seed_load_pulse = '1' then
                if seed_i = x"0000" then
                    lfsr_reg <= x"ACE1";
                else
                    lfsr_reg <= seed_i;
                end if;
            elsif state = S_GEN then
                lfsr_reg <= f_lfsr_step(f_lfsr_step(lfsr_reg));
            end if;
        end if;
    end process p_lfsr;

    -- Khoi 4: May trang thai Simon (FSM)
    safe_step_idx <= to_integer(step_idx_reg)
                     when to_integer(step_idx_reg) < G_MAX_SEQ_LEN
                     else 0;
    cur_seq_color <= seq_mem(safe_step_idx);

    p_fsm : process(clk, rst_n)
        variable v_gen_idx : integer range 0 to G_MAX_SEQ_LEN - 1;
    begin
        if rst_n = '0' then
            state              <= S_IDLE;
            seq_mem            <= (others => (others => '0'));
            round_reg          <= (others => '0');
            step_idx_reg       <= (others => '0');
            score_reg          <= (others => '0');
            ms_timer           <= (others => '0');
            win_reg            <= '0';
            fail_reg           <= '0';
            expected_color_reg <= "00";
            last_in_color_reg  <= "00";
            input_multi_err    <= '0';
            irq_event_reg      <= '0';
        elsif rising_edge(clk) then
            irq_event_reg <= '0';

            if soft_rst_i = '1' then
                state        <= S_IDLE;
                round_reg    <= (others => '0');
                step_idx_reg <= (others => '0');
                ms_timer     <= (others => '0');
                win_reg      <= '0';
                fail_reg     <= '0';
            else
                case state is
                    when S_IDLE =>
                        if start_pulse = '1' then
                            round_reg    <= to_unsigned(1, 6);
                            step_idx_reg <= (others => '0');
                            score_reg    <= (others => '0');
                            ms_timer     <= (others => '0');
                            win_reg      <= '0';
                            fail_reg     <= '0';
                            state        <= S_GEN;
                        end if;

                    when S_GEN =>
                        if round_reg >= 1 and to_integer(round_reg) <= G_MAX_SEQ_LEN then
                            v_gen_idx := to_integer(round_reg) - 1;
                        else
                            v_gen_idx := 0;
                        end if;
                        seq_mem(v_gen_idx) <= rand_color;
                        step_idx_reg       <= (others => '0');
                        ms_timer           <= (others => '0');
                        state              <= S_PRE_SHOW;

                    when S_PRE_SHOW =>
                        if tick_1ms = '1' then
                            if ms_timer >= eff_pre_ms - 1 then
                                ms_timer <= (others => '0');
                                state    <= S_SHOW_ON;
                            else
                                ms_timer <= ms_timer + 1;
                            end if;
                        end if;

                    when S_SHOW_ON =>
                        if tick_1ms = '1' then
                            if ms_timer >= eff_show_ms - 1 then
                                ms_timer <= (others => '0');
                                state    <= S_SHOW_GAP;
                            else
                                ms_timer <= ms_timer + 1;
                            end if;
                        end if;

                    when S_SHOW_GAP =>
                        if tick_1ms = '1' then
                            if ms_timer >= eff_gap_ms - 1 then
                                ms_timer <= (others => '0');
                                if step_idx_reg + 1 < round_reg then
                                    step_idx_reg <= step_idx_reg + 1;
                                    state        <= S_SHOW_ON;
                                else
                                    step_idx_reg <= (others => '0');
                                    state        <= S_WAIT_INPUT;
                                end if;
                            else
                                ms_timer <= ms_timer + 1;
                            end if;
                        end if;

                    when S_WAIT_INPUT =>
                        if player_in_valid = '1' then
                            last_in_color_reg  <= player_in_color;
                            expected_color_reg <= cur_seq_color;
                            input_multi_err    <= player_in_err;
                            state              <= S_CHECK;
                        end if;

                    when S_CHECK =>
                        if input_multi_err = '1' or (last_in_color_reg /= expected_color_reg) then
                            fail_reg      <= '1';
                            irq_event_reg <= '1';
                            ms_timer      <= (others => '0');
                            state         <= S_FAIL;
                        elsif step_idx_reg + 1 < round_reg then
                            step_idx_reg  <= step_idx_reg + 1;
                            state         <= S_WAIT_INPUT;
                        else
                            score_reg     <= round_reg;
                            irq_event_reg <= '1';
                            if round_reg >= eff_max_round then
                                win_reg  <= '1';
                                ms_timer <= (others => '0');
                                state    <= S_WIN;
                            else
                                round_reg <= round_reg + 1;
                                state     <= S_GEN;
                            end if;
                        end if;

                    when S_WIN | S_FAIL =>
                        if tick_1ms = '1' then
                            ms_timer <= ms_timer + 1;
                        end if;
                        if start_pulse = '1' then
                            round_reg    <= to_unsigned(1, 6);
                            step_idx_reg <= (others => '0');
                            score_reg    <= (others => '0');
                            ms_timer     <= (others => '0');
                            win_reg      <= '0';
                            fail_reg     <= '0';
                            state        <= S_GEN;
                        end if;
                end case;
            end if;
        end if;
    end process p_fsm;

    -- Khoi 4b: LED don bao chon dung / qua vong
    p_ok_flash : process(clk, rst_n)
    begin
        if rst_n = '0' then
            ok_mask  <= (others => '0');
            ok_timer <= (others => '0');
        elsif rising_edge(clk) then
            if (soft_rst_i = '1' or state = S_IDLE or state = S_SHOW_ON
                or state = S_SHOW_GAP or state = S_WIN or state = S_FAIL) then
                ok_mask  <= (others => '0');
                ok_timer <= (others => '0');
            elsif (state = S_CHECK and input_multi_err = '0'
                   and last_in_color_reg = expected_color_reg) then
                if step_idx_reg + 1 < round_reg then
                    ok_mask <= f_color_to_mask(last_in_color_reg);
                else
                    ok_mask <= "1111";
                end if;
                ok_timer <= (others => '0');
            elsif ok_mask /= "0000" and ok_mask /= "1111" and tick_1ms = '1' then
                if ok_timer >= to_unsigned(G_OK_FLASH_MS - 1, 16) then
                    ok_mask  <= (others => '0');
                    ok_timer <= (others => '0');
                else
                    ok_timer <= ok_timer + 1;
                end if;
            end if;
        end if;
    end process p_ok_flash;

    -- Khoi 5: Dieu khien hien thi LED RGB va LED don
    p_led_mux : process(state, cur_seq_color, btn_stable, ms_timer, rgb_pwm_en, ok_mask)
    begin
        led_mask <= "0000";
        rgb_o    <= (others => '0');

        case state is
            when S_SHOW_ON =>
                rgb_o    <= f_mask_to_rgb(f_color_to_mask(cur_seq_color), rgb_pwm_en);

            when S_WAIT_INPUT =>
                rgb_o    <= f_mask_to_rgb(btn_stable, rgb_pwm_en);
                led_mask <= ok_mask;

            when S_CHECK | S_GEN | S_PRE_SHOW =>
                led_mask <= ok_mask;

            when S_WIN =>
                led_mask <= "1111";
                case ms_timer(8 downto 7) is
                    when "00"   => rgb_o <= f_mask_to_rgb("0001", rgb_pwm_en);
                    when "01"   => rgb_o <= f_mask_to_rgb("0010", rgb_pwm_en);
                    when "10"   => rgb_o <= f_mask_to_rgb("0100", rgb_pwm_en);
                    when others => rgb_o <= f_mask_to_rgb("1000", rgb_pwm_en);
                end case;

            when S_FAIL =>
                led_mask <= "0000";
                if ms_timer(8) = '1' and rgb_pwm_en = '1' then
                    rgb_o <= "100100100100";
                end if;

            when others =>
                led_mask <= "0000";
                rgb_o    <= (others => '0');
        end case;
    end process p_led_mux;

    led_o            <= led_mask;
    active_color_o   <= cur_seq_color;
    active_valid_o   <= '1' when state = S_SHOW_ON else '0';

    btn_deb_o        <= btn_stable;
    state_o          <= std_logic_vector(to_unsigned(t_state'pos(state), 4));
    busy_o           <= '1' when (state /= S_IDLE and state /= S_WIN and state /= S_FAIL) else '0';
    showing_o        <= '1' when (state = S_PRE_SHOW or state = S_SHOW_ON or state = S_SHOW_GAP) else '0';
    wait_input_o     <= '1' when state = S_WAIT_INPUT else '0';

    win_o            <= win_reg;
    fail_o           <= fail_reg;
    round_o          <= std_logic_vector(round_reg);
    step_idx_o       <= std_logic_vector(step_idx_reg);
    score_o          <= std_logic_vector(score_reg);
    expected_color_o <= expected_color_reg;
    last_in_color_o  <= last_in_color_reg;
    irq_event_o      <= irq_event_reg;

end architecture rtl;
