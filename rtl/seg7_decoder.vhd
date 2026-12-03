library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity seg7_decoder is
    port (
        bcd_vao : in  std_logic_vector(3 downto 0);
        tat_led : in  std_logic;
        seg7_ra : out std_logic_vector(6 downto 0)
    );
end entity seg7_decoder;

architecture rtl of seg7_decoder is

begin

    process(bcd_vao, tat_led)
    begin
        if tat_led = '1' then
            seg7_ra <= "0000000";
        else
            case bcd_vao is
                when "0000" => seg7_ra <= "0111111";
                when "0001" => seg7_ra <= "0000110";
                when "0010" => seg7_ra <= "1011011";
                when "0011" => seg7_ra <= "1001111";
                when "0100" => seg7_ra <= "1100110";
                when "0101" => seg7_ra <= "1101101";
                when "0110" => seg7_ra <= "1111101";
                when "0111" => seg7_ra <= "0000111";
                when "1000" => seg7_ra <= "1111111";
                when "1001" => seg7_ra <= "1101111";
                when others => seg7_ra <= "0000000";
            end case;
        end if;
    end process;

end architecture rtl;
