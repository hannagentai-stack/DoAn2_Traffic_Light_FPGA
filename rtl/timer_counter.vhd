library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity timer_counter is
    port (
        clk_50m       : in  std_logic;
        rst_n         : in  std_logic;
        xung_tick_1hz : in  std_logic;
        tam_dung      : in  std_logic;
        nap_pha       : in  std_logic;
        chon_pha      : in  std_logic_vector(1 downto 0);
        co_het_gio    : out std_logic;
        bcd_a_chuc    : out std_logic_vector(3 downto 0);
        bcd_a_don_vi  : out std_logic_vector(3 downto 0);
        bcd_b_chuc    : out std_logic_vector(3 downto 0);
        bcd_b_don_vi  : out std_logic_vector(3 downto 0)
    );
end entity timer_counter;

architecture rtl of timer_counter is

    signal dem_lan_a         : natural range 0 to 63 := 25;
    signal dem_lan_b         : natural range 0 to 63 := 28;
    signal thanh_ghi_het_gio : std_logic := '0';

    procedure chuyen_sang_bcd(
        gia_tri_vao : in  natural range 0 to 63;
        chuc_ra     : out std_logic_vector(3 downto 0);
        don_vi_ra   : out std_logic_vector(3 downto 0)
    ) is
    begin
        if gia_tri_vao >= 60 then
            chuc_ra   := "0110";
            don_vi_ra := std_logic_vector(to_unsigned(gia_tri_vao - 60, 4));
        elsif gia_tri_vao >= 50 then
            chuc_ra   := "0101";
            don_vi_ra := std_logic_vector(to_unsigned(gia_tri_vao - 50, 4));
        elsif gia_tri_vao >= 40 then
            chuc_ra   := "0100";
            don_vi_ra := std_logic_vector(to_unsigned(gia_tri_vao - 40, 4));
        elsif gia_tri_vao >= 30 then
            chuc_ra   := "0011";
            don_vi_ra := std_logic_vector(to_unsigned(gia_tri_vao - 30, 4));
        elsif gia_tri_vao >= 20 then
            chuc_ra   := "0010";
            don_vi_ra := std_logic_vector(to_unsigned(gia_tri_vao - 20, 4));
        elsif gia_tri_vao >= 10 then
            chuc_ra   := "0001";
            don_vi_ra := std_logic_vector(to_unsigned(gia_tri_vao - 10, 4));
        else
            chuc_ra   := "0000";
            don_vi_ra := std_logic_vector(to_unsigned(gia_tri_vao, 4));
        end if;
    end procedure;

begin

    process(clk_50m, rst_n)
    begin
        if rst_n = '0' then
            dem_lan_a         <= 25;
            dem_lan_b         <= 28;
            thanh_ghi_het_gio <= '0';
        elsif rising_edge(clk_50m) then
            if nap_pha = '1' then
                thanh_ghi_het_gio <= '0';
                case chon_pha is
                    when "00" =>
                        dem_lan_a <= 25;
                        dem_lan_b <= 28;

                    when "01" =>
                        dem_lan_a <= 3;
                        dem_lan_b <= 3;

                    when "10" =>
                        dem_lan_a <= 33;
                        dem_lan_b <= 30;

                    when "11" =>
                        dem_lan_a <= 3;
                        dem_lan_b <= 3;

                    when others =>
                        dem_lan_a <= 25;
                        dem_lan_b <= 28;
                end case;

            elsif xung_tick_1hz = '1' and tam_dung = '0' then
                case chon_pha is
                    when "00" | "01" =>
                        if dem_lan_a = 1 then
                            thanh_ghi_het_gio <= '1';
                        end if;

                    when "10" | "11" =>
                        if dem_lan_b = 1 then
                            thanh_ghi_het_gio <= '1';
                        end if;

                    when others =>
                        null;
                end case;

                if dem_lan_a > 1 then
                    dem_lan_a <= dem_lan_a - 1;
                end if;

                if dem_lan_b > 1 then
                    dem_lan_b <= dem_lan_b - 1;
                end if;
            end if;
        end if;
    end process;

    co_het_gio <= thanh_ghi_het_gio when nap_pha = '0' else '0';

    process(dem_lan_a, dem_lan_b)
        variable tam_chuc_a, tam_don_vi_a : std_logic_vector(3 downto 0);
        variable tam_chuc_b, tam_don_vi_b : std_logic_vector(3 downto 0);
    begin
        chuyen_sang_bcd(dem_lan_a, tam_chuc_a, tam_don_vi_a);
        chuyen_sang_bcd(dem_lan_b, tam_chuc_b, tam_don_vi_b);

        bcd_a_chuc   <= tam_chuc_a;
        bcd_a_don_vi <= tam_don_vi_a;
        bcd_b_chuc   <= tam_chuc_b;
        bcd_b_don_vi <= tam_don_vi_b;
    end process;

end architecture rtl;
