library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fsm_controller is
    port (
        clk_50m          : in  std_logic;
        rst_n            : in  std_logic;
        xung_chop_1hz    : in  std_logic;
        co_het_gio       : in  std_logic;
        sw_ban_dem       : in  std_logic;
        sw_tam_dung      : in  std_logic;
        key_khan_cap_a_n : in  std_logic;
        key_khan_cap_b_n : in  std_logic;
        chon_pha         : out std_logic_vector(1 downto 0);
        nap_pha          : out std_logic;
        tat_seg7         : out std_logic;
        den_do_a         : out std_logic;
        den_vang_a       : out std_logic;
        den_xanh_a       : out std_logic;
        den_do_b         : out std_logic;
        den_vang_b       : out std_logic;
        den_xanh_b       : out std_logic
    );
end entity fsm_controller;

architecture rtl of fsm_controller is

    type kieu_trang_thai is (
        PHA_1,
        PHA_2,
        PHA_3,
        PHA_4,
        BAN_DEM,
        KHAN_CAP,
        KHAN_CAP_B
    );

    signal trang_thai_hien_tai : kieu_trang_thai := PHA_1;
    signal trang_thai_ke_tiep  : kieu_trang_thai := PHA_1;
    signal trang_thai_truoc_do : kieu_trang_thai := PHA_4;

begin

    process(clk_50m, rst_n)
    begin
        if rst_n = '0' then
            trang_thai_hien_tai <= PHA_1;
            trang_thai_truoc_do <= PHA_4;
        elsif rising_edge(clk_50m) then
            trang_thai_hien_tai <= trang_thai_ke_tiep;
            trang_thai_truoc_do <= trang_thai_hien_tai;
        end if;
    end process;

    nap_pha <= '1' when (trang_thai_hien_tai /= trang_thai_truoc_do) else '0';

    process(trang_thai_hien_tai, key_khan_cap_a_n, key_khan_cap_b_n, sw_ban_dem, sw_tam_dung, co_het_gio)
    begin
        trang_thai_ke_tiep <= trang_thai_hien_tai;

        if key_khan_cap_a_n = '0' then
            trang_thai_ke_tiep <= KHAN_CAP;
        elsif key_khan_cap_b_n = '0' then
            trang_thai_ke_tiep <= KHAN_CAP_B;
        elsif sw_ban_dem = '1' then
            trang_thai_ke_tiep <= BAN_DEM;
        elsif trang_thai_hien_tai = KHAN_CAP or trang_thai_hien_tai = BAN_DEM then
            trang_thai_ke_tiep <= PHA_1;
        elsif trang_thai_hien_tai = KHAN_CAP_B then
            trang_thai_ke_tiep <= PHA_3;
        elsif sw_tam_dung = '1' then
            trang_thai_ke_tiep <= trang_thai_hien_tai;
        else
            case trang_thai_hien_tai is
                when PHA_1 =>
                    if co_het_gio = '1' then
                        trang_thai_ke_tiep <= PHA_2;
                    end if;
                when PHA_2 =>
                    if co_het_gio = '1' then
                        trang_thai_ke_tiep <= PHA_3;
                    end if;
                when PHA_3 =>
                    if co_het_gio = '1' then
                        trang_thai_ke_tiep <= PHA_4;
                    end if;
                when PHA_4 =>
                    if co_het_gio = '1' then
                        trang_thai_ke_tiep <= PHA_1;
                    end if;
                when others =>
                    trang_thai_ke_tiep <= PHA_1;
            end case;
        end if;
    end process;

    process(trang_thai_hien_tai, xung_chop_1hz)
    begin
        chon_pha   <= "00";
        tat_seg7   <= '0';
        den_do_a   <= '0';
        den_vang_a <= '0';
        den_xanh_a <= '0';
        den_do_b   <= '0';
        den_vang_b <= '0';
        den_xanh_b <= '0';

        case trang_thai_hien_tai is
            when PHA_1 =>
                chon_pha   <= "00";
                den_xanh_a <= '1';
                den_do_b   <= '1';

            when PHA_2 =>
                chon_pha   <= "01";
                den_vang_a <= '1';
                den_do_b   <= '1';

            when PHA_3 =>
                chon_pha   <= "10";
                den_do_a   <= '1';
                den_xanh_b <= '1';

            when PHA_4 =>
                chon_pha   <= "11";
                den_do_a   <= '1';
                den_vang_b <= '1';

            when BAN_DEM =>
                chon_pha   <= "00";
                tat_seg7   <= '1';
                den_vang_a <= xung_chop_1hz;
                den_vang_b <= xung_chop_1hz;

            when KHAN_CAP =>
                chon_pha   <= "00";
                den_xanh_a <= '1';
                den_do_b   <= '1';

            when KHAN_CAP_B =>
                chon_pha   <= "10";
                den_do_a   <= '1';
                den_xanh_b <= '1';

            when others =>
                chon_pha <= "00";
                den_do_a <= '1';
                den_do_b <= '1';
        end case;
    end process;

end architecture rtl;
