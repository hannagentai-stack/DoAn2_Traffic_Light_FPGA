library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity traffic_light_top is
    generic (
        SIMULATION : boolean := false
    );
    port (
        CLOCK_50  : in  std_logic;
        KEY       : in  std_logic_vector(2 downto 0);
        SW        : in  std_logic_vector(1 downto 0);
        LEDR      : out std_logic_vector(3 downto 0);
        LEDG      : out std_logic_vector(1 downto 0);
        HEX_A_SEG : out std_logic_vector(6 downto 0);
        HEX_A_DIG : out std_logic_vector(1 downto 0);
        HEX_B_SEG : out std_logic_vector(6 downto 0);
        HEX_B_DIG : out std_logic_vector(1 downto 0)
    );
end entity traffic_light_top;

architecture structural of traffic_light_top is

    function debounce_cycles(sim : boolean) return positive is
    begin
        if sim then return 3; else return 500000; end if;
    end function;

    constant DEBOUNCE_LIMIT : positive := debounce_cycles(SIMULATION);
    signal reset_meta, reset_sync : std_logic := '0';
    signal reset_count : natural range 0 to DEBOUNCE_LIMIT - 1 := 0;
    signal rst_n_s : std_logic := '0';
    signal control_meta, control_sync, control_clean : std_logic_vector(3 downto 0) := (others => '1');
    type debounce_counts is array (0 to 3) of natural range 0 to DEBOUNCE_LIMIT - 1;
    signal control_count : debounce_counts := (others => 0);
    attribute altera_attribute : string;
    attribute altera_attribute of reset_meta, reset_sync, control_meta, control_sync : signal is
        "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS";

    signal xung_tick_1hz_s : std_logic;
    signal xung_chop_1hz_s : std_logic;
    signal co_het_gio_s    : std_logic;
    signal chon_pha_s      : std_logic_vector(1 downto 0);
    signal nap_pha_s       : std_logic;
    signal tat_seg7_s      : std_logic;

    signal bcd_a_chuc_s    : std_logic_vector(3 downto 0);
    signal bcd_a_don_vi_s  : std_logic_vector(3 downto 0);
    signal bcd_b_chuc_s    : std_logic_vector(3 downto 0);
    signal bcd_b_don_vi_s  : std_logic_vector(3 downto 0);

    signal sw_ban_dem_s    : std_logic;
    signal sw_tam_dung_s   : std_logic;

    signal den_do_a_s      : std_logic;
    signal den_vang_a_s    : std_logic;
    signal den_xanh_a_s    : std_logic;
    signal den_do_b_s      : std_logic;
    signal den_vang_b_s    : std_logic;
    signal den_xanh_b_s    : std_logic;

    function lay_nguong_quet(co_mo_phong : boolean) return natural is
    begin
        if co_mo_phong then
            return 5;
        else
            return 50000;
        end if;
    end function;

    constant NGUONG_BO_DEM_QUET : natural := lay_nguong_quet(SIMULATION);

    signal bo_dem_quet     : natural range 0 to NGUONG_BO_DEM_QUET - 1 := 0;
    signal chon_vi_tri_led : std_logic := '0';
    signal bcd_a_mux       : std_logic_vector(3 downto 0);
    signal bcd_b_mux       : std_logic_vector(3 downto 0);

begin

    process(CLOCK_50, KEY(0))
    begin
        if KEY(0) = '0' then
            reset_meta <= '0'; reset_sync <= '0';
            reset_count <= 0; rst_n_s <= '0';
        elsif rising_edge(CLOCK_50) then
            reset_meta <= '1'; reset_sync <= reset_meta;
            if reset_sync = '0' then
                reset_count <= 0; rst_n_s <= '0';
            elsif reset_count = DEBOUNCE_LIMIT - 1 then
                rst_n_s <= '1';
            else
                reset_count <= reset_count + 1;
            end if;
        end if;
    end process;

    process(CLOCK_50, rst_n_s)
    begin
        if rst_n_s = '0' then
            control_meta <= (others => '1');
            control_sync <= (others => '1');
            control_clean <= (others => '1');
            control_count <= (others => 0);
        elsif rising_edge(CLOCK_50) then
            control_meta <= SW & KEY(2 downto 1);
            control_sync <= control_meta;
            for i in 0 to 3 loop
                if control_sync(i) = control_clean(i) then
                    control_count(i) <= 0;
                elsif control_count(i) = DEBOUNCE_LIMIT - 1 then
                    control_clean(i) <= control_sync(i);
                    control_count(i) <= 0;
                else
                    control_count(i) <= control_count(i) + 1;
                end if;
            end loop;
        end if;
    end process;

    khoi_chia_tan: entity work.clk_divider
        generic map (
            SIMULATION => SIMULATION
        )
        port map (
            clk_50m       => CLOCK_50,
            rst_n         => rst_n_s,
            nap_lai_giay  => nap_pha_s,
            tam_dung      => sw_tam_dung_s,
            xung_tick_1hz => xung_tick_1hz_s,
            xung_chop_1hz => xung_chop_1hz_s
        );

    sw_ban_dem_s  <= not control_clean(2);
    sw_tam_dung_s <= not control_clean(3);

    khoi_dieu_khien_fsm: entity work.fsm_controller
        port map (
            clk_50m          => CLOCK_50,
            rst_n            => rst_n_s,
            xung_chop_1hz    => xung_chop_1hz_s,
            co_het_gio       => co_het_gio_s,
            sw_ban_dem       => sw_ban_dem_s,
            sw_tam_dung      => sw_tam_dung_s,
            key_khan_cap_a_n => control_clean(0),
            key_khan_cap_b_n => control_clean(1),
            chon_pha         => chon_pha_s,
            nap_pha          => nap_pha_s,
            tat_seg7         => tat_seg7_s,
            den_do_a         => den_do_a_s,
            den_vang_a       => den_vang_a_s,
            den_xanh_a       => den_xanh_a_s,
            den_do_b         => den_do_b_s,
            den_vang_b       => den_vang_b_s,
            den_xanh_b       => den_xanh_b_s
        );

    khoi_dem_thoi_gian: entity work.timer_counter
        port map (
            clk_50m       => CLOCK_50,
            rst_n         => rst_n_s,
            xung_tick_1hz => xung_tick_1hz_s,
            tam_dung      => sw_tam_dung_s,
            nap_pha       => nap_pha_s,
            chon_pha      => chon_pha_s,
            co_het_gio    => co_het_gio_s,
            bcd_a_chuc    => bcd_a_chuc_s,
            bcd_a_don_vi  => bcd_a_don_vi_s,
            bcd_b_chuc    => bcd_b_chuc_s,
            bcd_b_don_vi  => bcd_b_don_vi_s
        );

    process(CLOCK_50, rst_n_s)
    begin
        if rst_n_s = '0' then
            bo_dem_quet     <= 0;
            chon_vi_tri_led <= '0';
        elsif rising_edge(CLOCK_50) then
            if bo_dem_quet = NGUONG_BO_DEM_QUET - 1 then
                bo_dem_quet     <= 0;
                chon_vi_tri_led <= not chon_vi_tri_led;
            else
                bo_dem_quet     <= bo_dem_quet + 1;
            end if;
        end if;
    end process;

    bcd_a_mux <= bcd_a_don_vi_s when chon_vi_tri_led = '0' else bcd_a_chuc_s;
    bcd_b_mux <= bcd_b_don_vi_s when chon_vi_tri_led = '0' else bcd_b_chuc_s;

    HEX_A_DIG(0) <= '1' when (chon_vi_tri_led = '0' and tat_seg7_s = '0') else '0';
    HEX_A_DIG(1) <= '1' when (chon_vi_tri_led = '1' and tat_seg7_s = '0') else '0';
    HEX_B_DIG(0) <= '1' when (chon_vi_tri_led = '0' and tat_seg7_s = '0') else '0';
    HEX_B_DIG(1) <= '1' when (chon_vi_tri_led = '1' and tat_seg7_s = '0') else '0';

    khoi_giai_ma_hex_a: entity work.seg7_decoder
        port map (
            bcd_vao => bcd_a_mux,
            tat_led => tat_seg7_s,
            seg7_ra => HEX_A_SEG
        );

    khoi_giai_ma_hex_b: entity work.seg7_decoder
        port map (
            bcd_vao => bcd_b_mux,
            tat_led => tat_seg7_s,
            seg7_ra => HEX_B_SEG
        );

    process(den_xanh_a_s, den_xanh_b_s, den_vang_a_s, den_vang_b_s, den_do_a_s, den_do_b_s)
    begin
        if (den_xanh_a_s = '1' and den_xanh_b_s = '1') or
           (den_xanh_a_s = '1' and den_vang_b_s = '1') or
           (den_vang_a_s = '1' and den_xanh_b_s = '1') then
            LEDG(0) <= '0';
            LEDG(1) <= '0';
            LEDR(0) <= '0';
            LEDR(1) <= '1';
            LEDR(2) <= '0';
            LEDR(3) <= '1';
        else
            LEDG(0) <= den_xanh_a_s;
            LEDG(1) <= den_xanh_b_s;
            LEDR(0) <= den_vang_a_s;
            LEDR(1) <= den_do_a_s;
            LEDR(2) <= den_vang_b_s;
            LEDR(3) <= den_do_b_s;
        end if;
    end process;

end architecture structural;
