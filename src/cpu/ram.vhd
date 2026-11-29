-- Nes Work RAM
-- 2KB memory
-- Asynchronous. So, data values just get updated without a clk and only get accessed when the CPU wants to read or write to it.

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity RAM is
	port (		
		DIN: in std_logic_vector (7 downto 0);
		DOUT: out std_logic_vector (7 downto 0);
		ADDR : in std_logic_vector (15 downto 0) := "0000000000000000";
		RD : in std_logic;
		WRT : in std_logic;
		ENABLE : in std_logic;
		RST : in std_logic
	);

end RAM;


architecture reg of RAM is
	type mem is array (0 to 2047) of std_logic_vector (7 downto 0); -- 2KB memory
	signal data : mem := (
		0      => x"A9",
		1      => x"F1",
		2      => x"A2",
		3      => x"0F",
		4      => x"A0",
		5		 => x"02",
		6      => x"85",
		7      => x"A0",
		8      => x"86",
		9      => x"B0",
		10     => x"84",
		11     => x"C0",
		12     => x"A5",
		13     => x"B0",
		14     => x"A5",
		15     => x"C0",
		16     => x"A5",
		17     => x"A0",
		
		others => x"00"
	);

	--signal data : mem;
	
	
	signal loc : integer range 0 to 2047;
	signal output : std_logic_vector (7 downto 0);
	
	signal control : std_logic_vector (2 downto 0);
	
	
	

begin

	loc <= to_integer(unsigned(ADDR));
				
	control <= ENABLE & RD & WRT;
	
	output <= data(loc) when control = "110" else
				 "ZZZZZZZZ";
	
	data(loc) <= DIN when control = "101" else
					  data(loc);
	
	DOUT <= output;
	
end reg;


