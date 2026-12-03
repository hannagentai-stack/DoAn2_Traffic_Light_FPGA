library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity clk_divider is
    generic (
        SIMULATION : boolean := false
    );
    port (
        clk_50m       : in  std_logic;
        rst_n         : in  std_logic;
        nap_lai_giay  : in  std_logic := '0';
        tam_dung      : in  std_logic := '0';
        xung_tick_1hz : out std_logic;
        xung_chop_1hz : out std_logic
    );
end entity clk_divider;

architecture rtl of clk_divider is

    constant CHU_KY_DAY_PHAN_CUNG : natural := 50000000;
    constant NUA_CHU_KY_PHAN_CUNG : natural := 25000000;

    constant CHU_KY_DAY_MO_PHONG  : natural := 50;
    constant NUA_CHU_KY_MO_PHONG  : natural := 25;

    function lay_chu_ky_day(co_mo_phong : boolean) return natural is
    begin
        if co_mo_phong then
            return CHU_KY_DAY_MO_PHONG;
        else
            return CHU_KY_DAY_PHAN_CUNG;
        end if;
    end function;

    function lay_nua_chu_ky(co_mo_phong : boolean) return natural is
    begin
        if co_mo_phong then
            return NUA_CHU_KY_MO_PHONG;
        else
            return NUA_CHU_KY_PHAN_CUNG;
        end if;
    end function;

    constant GIOI_HAN_DEM     : natural := lay_chu_ky_day(SIMULATION);
    constant GIOI_HAN_NUA_DEM : natural := lay_nua_chu_ky(SIMULATION);

    signal thanh_ghi_dem  : natural range 0 to GIOI_HAN_DEM - 1 := 0;
    signal thanh_ghi_chop : std_logic := '1';
    signal dem_giay       : natural range 0 to GIOI_HAN_DEM - 1 := 0;

begin

    process(clk_50m, rst_n)
    begin
        if rst_n = '0' then
            thanh_ghi_dem  <= 0;
            thanh_ghi_chop <= '1';
        elsif rising_edge(clk_50m) then
            if thanh_ghi_dem = GIOI_HAN_DEM - 1 then
                thanh_ghi_dem  <= 0;
                thanh_ghi_chop <= '1';
            elsif thanh_ghi_dem = GIOI_HAN_NUA_DEM - 1 then
                thanh_ghi_dem  <= thanh_ghi_dem + 1;
                thanh_ghi_chop <= '0';
            else
                thanh_ghi_dem  <= thanh_ghi_dem + 1;
            end if;
        end if;
    end process;

    process(clk_50m, rst_n)
    begin
        if rst_n = '0' then
            dem_giay <= 0;
        elsif rising_edge(clk_50m) then
            if nap_lai_giay = '1' then
                dem_giay <= 0;
            elsif tam_dung = '0' then
                if dem_giay = GIOI_HAN_DEM - 1 then
                    dem_giay <= 0;
                else
                    dem_giay <= dem_giay + 1;
                end if;
            end if;
        end if;
    end process;

    xung_tick_1hz <= '1' when dem_giay = GIOI_HAN_DEM - 1 and
                            nap_lai_giay = '0' and tam_dung = '0' and rst_n = '1' else '0';
    xung_chop_1hz <= thanh_ghi_chop;

end architecture rtl;
