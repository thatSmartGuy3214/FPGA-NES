-- NES CPU
-- I will only be implementing the official opcodes. I'm too lazy to implement the unofficial codes.
-- Hexidecimal is the number system that is utilised by the NES
-- I will also try to document the instruction cycle as much as possible(So that I don't confuse myself)

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;


entity CPU is
	port (
		-- Clock
		clk : in std_logic;
		
		-- BUSES
		DIN : in std_logic_vector (7 downto 0);
		DOUT : out std_logic_vector (7 downto 0);
		ADDR : out std_logic_vector (15 downto 0) := "0000000000000000";
		R_W : out std_logic; -- Bit for reading and writing; 0 - Write, 1 - Read
		RAM_ENABLE : out std_logic := '0';
		PPU_ENABLE : out std_logic := '0';
		CART_ENABLE : out std_logic := '0';
		
		IRQ : in std_logic; -- Interrupt pin (Negative logic)
		NMI : in std_logic; -- Non Maskable Interrupt Pin (Negative logic)
		
		-- Controller enable pins (Negative logic)
		OE1 : out std_logic;
		OE2 : out std_logic;
		
		-- Controller output pins
		OUT1 : out std_logic;
		OUT2 : out std_logic;
		OUT3 : out std_logic;
		
		-- Audio pins
		AD1 : out std_logic;
		AD2 : out std_logic;
		
		
		RST : in std_logic; -- Negative logicl; puts cpu in reset state where all pins are in high impedance. (except pin2)
		
		-- Signals for testing, comment out in later.
		A_reg : out std_logic_vector (7 downto 0); 
		X_reg : out std_logic_vector (7 downto 0);
		Y_reg : out std_logic_vector (7 downto 0);
		status : out std_logic_vector (7 downto 0)
	
	);

end CPU;

architecture processor of CPU is

	type addr_mode is 
	( ZERO_PAGE, I_ZERO_PAGE_X, I_ZERO_PAGE_Y, ABSOLUTE, I_ABS_X, I_ABS_Y, INDIRECT, IMPLIED, 
	ACCUMALATOR, IMMEDIATE, REL, I_INDIRECT, INDIRECT_I); -- Addressing modes (In the  order found in the NESDoc.pdf)
	
	type opcode is 
		(
		LDA,
		STA,
		LDX,
		STX,
		LDY,
		STY,
		ADC,
		SBC,
		AND_CODE,
		ORA,
		SEC,
		CLC,
		EOR,
		CMP,
		CPX,
		CPY,
		NOP, 
		ASL,
		TAX,
		TAY,
		TXA, 
		TYA,
		INC,
		DEC
			
		);
	
	type operation is
		(
			FETCH_CODE,
			FETCH_FROM_ADDR,
			FETCH_ZERO_PAGE,
			FETCH_LOW_BYTE,
			FETCH_HIGH_BYTE,
			USE_VALUE,
			DUMMY_WRITE,
			DUMMY_READ,
			WRITE_TO_ADDR
		);
	
	-- clock enable system to use a single clock (Avoid unnessary synthesis issues)
	signal counter : integer range 0 to 1 := 0;
	signal phase1 : std_logic := '0'; -- ON when counter is 0
	signal phase2 : std_logic := '0'; -- ON when counter is 1
	
	-- Registers
	-- Special purpose
	signal PC : integer range 0 to 65535 := 0; -- Program Counter (Might change this later. Just very inconvenient to do converesions between unsigned integers and std_logic vector)
	signal SP : integer range 0 to 255 := 0; -- Stack pointer (The stack has 256 entries)
	signal P : std_logic_vector (7 downto 0) := "00000000"; -- Status register
	signal IR : opcode; -- Instruction register (Holds the current instruction)
	
		
	-- General
	signal A : std_logic_vector (7 downto 0); -- Accumulator
	signal X : std_logic_vector (7 downto 0);
	signal Y : std_logic_vector (7 downto 0);
	
	signal curr_op : operation := FETCH_CODE;
	signal mode : addr_mode;
	
	signal address : std_logic_vector (15 downto 0); 
	
	signal low_byte : std_logic_vector (7 downto 0);
	signal high_byte : std_logic_vector (7 downto 0);
	
	signal temp : std_logic_vector (7 downto 0);
	signal temp_result : std_logic_vector (7 downto 0);
	
begin
	
	phase_ctrl: process(clk)
	begin
		
		phase1 <= not clk;
		phase2 <= clk;

	end process;
	
	phi1: process(phase1) -- Establish the read/write signal and address
	begin
		
		if rising_edge(phase1) then
			
			if curr_op = FETCH_CODE then
				address <= std_logic_vector(to_unsigned(PC, 16));
				R_W <= '1';
			else
				
				case mode is
					when IMMEDIATE =>
						
						case IR is 
							when LDA =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							when LDX => 
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							when LDY => 
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							when ADC =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							when SBC =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							
							when AND_CODE =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							
							when ORA =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							
							when EOR =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							
							when CMP =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							
							when CPX =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							
							when CPY =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							
							
						
						end case;
						
						
					when ZERO_PAGE =>
						
						if curr_op = FETCH_ZERO_PAGE then
							address <= std_logic_vector(to_unsigned(PC, 16));
							R_W <= '1';
						elsif (curr_op = FETCH_FROM_ADDR) or (curr_op = DUMMY_WRITE) or (curr_op = WRITE_TO_ADDR) then
						
							case IR is
								when LDA =>			
									address <= std_logic_vector("00000000" & low_byte);
									R_W <= '1';
								
								when LDX =>			
									address <= std_logic_vector("00000000" & low_byte);
									R_W <= '1';
								
								when LDY =>			
									address <= std_logic_vector("00000000" & low_byte);
									R_W <= '1';
								
								when ADC =>
									address <= std_logic_vector("00000000" & low_byte);
									R_W <= '1';
								
								when AND_CODE =>
									address <= std_logic_vector("00000000" & low_byte);
									R_W <= '1';
								
								when STA =>
									address <= std_logic_vector("00000000" & low_byte);
									R_W <= '0';
								
								when STX =>
									address <= std_logic_vector("00000000" & low_byte);
									R_W <= '0';
								
								when STY =>
									address <= std_logic_vector("00000000" & low_byte);
									R_W <= '0';
								
								when ASL =>
									address <= std_logic_vector("00000000" & low_byte);
									if curr_op = FETCH_FROM_ADDR then
										R_W <= '1';
									elsif (curr_op = DUMMY_WRITE) or (curr_op = WRITE_TO_ADDR) then
										R_W <= '0';
									end if;
								
								when INC =>
									address <= std_logic_vector("00000000" & low_byte);
									if curr_op = FETCH_FROM_ADDR then
										R_W <= '1';
									elsif (curr_op = DUMMY_WRITE) or (curr_op = WRITE_TO_ADDR) then
										R_W <= '0';
									end if;
								
								when DEC =>
									address <= std_logic_vector("00000000" & low_byte);
									if curr_op = FETCH_FROM_ADDR then
										R_W <= '1';
									elsif (curr_op = DUMMY_WRITE) or (curr_op = WRITE_TO_ADDR) then
										R_W <= '0';
									end if;
								
								when others =>
									R_W <= '1';
							
							end case;
						
						end if;
						
					when I_ZERO_PAGE_X =>
						AD1 <= '0';
					when I_ZERO_PAGE_Y =>
						AD1 <= '0';
					when ABSOLUTE =>
						AD1 <= '0';
					when I_ABS_X =>
						AD1 <= '0';
					when I_ABS_Y =>
						AD1 <= '0';
					when INDIRECT =>
						AD1 <= '0';
					when IMPLIED =>
						
						case IR is
						
							when SEC =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
								
							when CLC =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							
							when NOP =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							
							when TAX =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							
							when TAY =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							
							when TXA =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
							
							when TYA =>
								address <= std_logic_vector(to_unsigned(PC, 16));
								R_W <= '1';
								
							when others =>
								R_W <= '1';
						
						end case;
						
					when ACCUMALATOR =>
						AD1 <= '0';
					when REL =>
						AD1 <= '0';
					when I_INDIRECT =>
						AD1 <= '0';
					when INDIRECT_I =>
						AD1 <= '0';
				
				end case;
				
			end if;
			
		
		end if;
	
	end process;
	
	phi2: process(phase2) -- Do actual bus stuff
		variable sum : unsigned (8 downto 0);
		variable result : std_logic_vector(7 downto 0);
		variable complement : signed (7 downto 0);
		
	begin
		if rising_edge(phase2) then
			
			if curr_op = FETCH_CODE then
				case (DIN) is
					
					when x"A9" =>
						IR <= LDA;
						curr_op <= USE_VALUE;
						mode <= IMMEDIATE;
						PC <= PC + 1;
					
					when x"A5" =>
						IR <= LDA;
						curr_op <= FETCH_ZERO_PAGE;
						mode <= ZERO_PAGE;
						PC <= PC + 1;
					
					when x"85" =>
						IR <= STA;
						curr_op <= FETCH_ZERO_PAGE;
						mode <= ZERO_PAGE;
						PC <= PC + 1;
					
					when x"A2" =>
						IR <= LDX;
						curr_op <= USE_VALUE;
						mode <= IMMEDIATE;
						PC <= PC + 1;
					
					when x"A6" =>
						IR <= LDX;
						curr_op <= FETCH_ZERO_PAGE;
						mode <= ZERO_PAGE;
						PC <= PC + 1;
					
					when x"86" =>
						IR <= STX;
						curr_op <= FETCH_ZERO_PAGE;
						mode <= ZERO_PAGE;
						PC <= PC + 1;
					
					when x"A0" =>
						IR <= LDY;
						curr_op <= USE_VALUE;
						mode <= IMMEDIATE;
						PC <= PC + 1;
					
					when x"A4" =>
						IR <= LDY;
						curr_op <= FETCH_ZERO_PAGE;
						mode <= ZERO_PAGE;
						PC <= PC + 1;
					
					when x"84" =>
						IR <= STY;
						curr_op <= FETCH_ZERO_PAGE;
						mode <= ZERO_PAGE;
						PC <= PC + 1;
					
					when x"69" =>
						IR <= ADC;
						curr_op <= USE_VALUE;
						mode <= IMMEDIATE;
						PC <= PC + 1;
					
					when x"65" =>
						IR <= ADC;
						curr_op <= FETCH_ZERO_PAGE;
						mode <= ZERO_PAGE;
						PC <= PC + 1;
					
					when x"E9" =>
						IR <= SBC;
						curr_op <= USE_VALUE;
						mode <= IMMEDIATE;
						PC <= PC + 1;
					 
					when x"29" =>
						IR <= AND_CODE;
						curr_op <= USE_VALUE;
						mode <= IMMEDIATE;
						PC <= PC + 1;
					
					when x"25" =>
						IR <= AND_CODE;
						curr_op <= FETCH_ZERO_PAGE;
						mode <= ZERO_PAGE;
						PC <= PC + 1;
						
					when x"09" =>
						IR <= ORA;
						curr_op <= USE_VALUE;
						mode <= IMMEDIATE;
						PC <= PC + 1;
					 
					when x"38" =>
						IR <= SEC;
						curr_op <= USE_VALUE;
						mode <= IMPLIED;
					
					when x"18" =>
						IR <= CLC;
						curr_op <= USE_VALUE;
						mode <= IMPLIED;
					
					when x"49" =>
						IR <= EOR;
						curr_op <= USE_VALUE;
						mode <= IMMEDIATE;
						PC <= PC + 1;
					
					when x"C9" =>
						IR <= CMP;
						curr_op <= USE_VALUE;
						mode <= IMMEDIATE;
						PC <= PC + 1;
					
					when x"E0" =>
						IR <= CPX;
						curr_op <= USE_VALUE;
						mode <= IMMEDIATE;
						PC <= PC + 1;
					
					when x"C0" =>
						IR <= CPY;
						curr_op <= USE_VALUE;
						mode <= IMMEDIATE;
						PC <= PC + 1;
						
					when x"EA" =>
						IR <= NOP;
						curr_op <= DUMMY_READ;
						mode <= IMPLIED;
						--PC <= PC + 1;
					
					when x"06" =>
						IR <= ASL;
						curr_op <= FETCH_ZERO_PAGE;
						mode <= ZERO_PAGE;
						PC <= PC + 1;
					
					when x"AA" =>
						IR <= TAX;
						curr_op <= USE_VALUE;
						mode <= IMPLIED;
					
					when x"A8" =>
						IR <= TAY;
						curr_op <= USE_VALUE;
						mode <= IMPLIED;
					
					when x"8A" =>
						IR <= TXA;
						curr_op <= USE_VALUE;
						mode <= IMPLIED;
					
					when x"98" =>
						IR <= TYA;
						curr_op <= USE_VALUE;
						mode <= IMPLIED;
					
					when x"E6" =>
						IR <= INC;
						curr_op <= FETCH_ZERO_PAGE;
						mode <= ZERO_PAGE;
						PC <= PC + 1;
					
					when x"C6" =>
						IR <= DEC;
						curr_op <= FETCH_ZERO_PAGE;
						mode <= ZERO_PAGE;
						PC <= PC + 1;
						
					when others => 
						PC <= PC + 1; -- MUST CHANGE!!!! NOT THE BEST WAY TO DEAL WITH INVALID(UNOFFICIAL) OPCODES
				
				end case;
				
			else
				
				case (mode) is
					
					when IMMEDIATE =>
						
						case IR is 
							when LDA =>
								A <= DIN;
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							when LDX =>
								X <= DIN;
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							when LDY =>
								Y <= DIN;
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							when ADC =>
								sum := unsigned("0" & A) + unsigned("0" & DIN) + unsigned'('0' & P(0));
								result := std_logic_vector(sum(7 downto 0));
								-- Set flags
								
								P(0) <= sum(8);
								
								if result = "00000000" then
									P(1) <= '1';
								else
									P(1) <= '0';
								end if;
											
								P(6) <= (result(7) xor A(7)) and (result(7) xor DIN(7));
								P(7) <= result(7);
								
								A <= result;
									
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							
							when SBC =>
								complement := -(signed(DIN));
								sum := unsigned("0" & A) + unsigned("0" & complement) + unsigned'('0' & P(0));
								result := std_logic_vector(sum(7 downto 0));
								
								P(0) <= sum(8);
								
								if result = "00000000" then
									P(1) <= '1';
								else
									P(1) <= '0';
								end if;
											
								P(6) <= (result(7) xor A(7)) and (result(7) xnor DIN(7));
								P(7) <= result(7);
								
								A <= result;
									
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							
							when AND_CODE =>
								result := A AND DIN;
								
								if result = "00000000" then
									P(1) <= '1';
								else
									P(1) <= '0';
								end if;
								P(7) <= result(7);
								
								A <= result;
									
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							
							when ORA =>
								result := A OR DIN;
								
								if result = "00000000" then
									P(1) <= '1';
								else
									P(1) <= '0';
								end if;
								P(7) <= result(7);
								
								A <= result;
									
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							
							when EOR =>
								result := A XOR DIN;
								
								if result = "00000000" then
									P(1) <= '1';
								else 
									P(1) <= '0';
								end if;
								P(7) <= result(7);
								
								A <= result;
								
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							
							when CMP =>
								sum := unsigned('0' & A) - unsigned('0' & DIN);
								result := std_logic_vector(sum(7 downto 0));
								
								if A >= DIN then
									P(0) <= '1';
								else
									P(0) <= '0';
								end if;
								
								if A = DIN then
									P(1) <= '1';
								else
									P(1) <= '0';
								end if;
								
								P(7) <= result(7);
								
								
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							
							when CPX =>
								sum := unsigned('0' & X) - unsigned('0' & DIN);
								result := std_logic_vector(sum(7 downto 0));
								
								if X >= DIN then
									P(0) <= '1';
								else
									P(0) <= '0';
								end if;
								
								if X = DIN then
									P(1) <= '1';
								else
									P(1) <= '0';
								end if;
								
								P(7) <= result(7);
								
								
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							
							when CPY =>
								sum := unsigned('0' & Y) - unsigned('0' & DIN);
								result := std_logic_vector(sum(7 downto 0));
								
								if Y >= DIN then
									P(0) <= '1';
								else
									P(0) <= '0';
								end if;
								
								if Y = DIN then
									P(1) <= '1';
								else
									P(1) <= '0';
								end if;
								
								P(7) <= result(7);
								
								curr_op <= FETCH_CODE;	
								PC <= PC + 1;
						
						end case;
						
						
					when ZERO_PAGE =>
						
						if curr_op = FETCH_ZERO_PAGE then
							low_byte <= DIN;
							
							case IR is
							
								when STA =>
									curr_op <= WRITE_TO_ADDR;
								
								when STX =>
									curr_op <= WRITE_TO_ADDR;
									
								when STY =>
									curr_op <= WRITE_TO_ADDR;
							
								when others =>
									curr_op <= FETCH_FROM_ADDR;
							
							end case;
							
						elsif (curr_op = FETCH_FROM_ADDR) or (curr_op = DUMMY_WRITE) or (curr_op = WRITE_TO_ADDR) then
					
							case IR is
							
								when LDA =>
									A <= DIN;
									PC <= PC + 1;
									curr_op <= FETCH_CODE;
								
								when LDX =>
									X <= DIN;
									curr_op <= FETCH_CODE;
									PC <= PC + 1;
								
								when LDY =>
									Y <= DIN;
									curr_op <= FETCH_CODE;
									PC <= PC + 1;
								
								when ADC =>
									sum := unsigned("0" & A) + unsigned("0" & DIN) + unsigned'('0' & P(0));
									result := std_logic_vector(sum(7 downto 0));
									-- Set flags
									
									P(0) <= sum(8);
									
									if result = "00000000" then
										P(1) <= '1';
									else
										P(1) <= '0';
									end if;
												
									P(6) <= (result(7) xor A(7)) and (result(7) xor DIN(7));
									P(7) <= result(7);
									
									A <= result;
										
									curr_op <= FETCH_CODE;
									PC <= PC + 1;
								
								when AND_CODE =>
									result := A AND DIN;
									
									if result = "00000000" then
										P(1) <= '1';
									else
										P(1) <= '0';
									end if;
									P(7) <= result(7);
									
									A <= result;
										
									curr_op <= FETCH_CODE;
									PC <= PC + 1;
								
								when ASL =>
									
									if curr_op = FETCH_FROM_ADDR then
										P(0) <= DIN(7);
										temp <= DIN;
										temp_result <= DIN(6 downto 0) & '0';
										curr_op <= DUMMY_WRITE;
										
									elsif curr_op = DUMMY_WRITE then
										if temp_result = "00000000" then
											P(1) <= '1';
										else
											P(1) <= '0';
										end if;
										P(7) <= temp_result(7);
										
										curr_op <= WRITE_TO_ADDR;
										DOUT <= temp;
										
									elsif curr_op = WRITE_TO_ADDR then
										DOUT <= temp_result;
										curr_op <= FETCH_CODE;
										PC <= PC + 1;
									
									end if;
								
								when STA =>
									DOUT <= A;
									PC <= PC + 1;
									curr_op <= FETCH_CODE;
								
								when STX =>
									DOUT <= X;
									PC <= PC + 1;
									curr_op <= FETCH_CODE;
									
								when STY =>
									DOUT <= Y;
									PC <= PC + 1;
									curr_op <= FETCH_CODE;
									
								when INC =>
									
									if curr_op = FETCH_FROM_ADDR then
										temp <= DIN;
										sum := unsigned('0' & DIN) + to_unsigned(1, 8);
										temp_result <= std_logic_vector(sum(7 downto 0));
										curr_op <= DUMMY_WRITE;
									
									elsif curr_op = DUMMY_WRITE then
										DOUT <= temp;
										
										if temp_result = "00000000" then
											P(1) <= '1';
										else
											P(1) <= '0';
										end if;
										P(7) <= temp_result(7);
										
										DOUT <= temp;
										curr_op <= WRITE_TO_ADDR;
									
									elsif curr_op = WRITE_TO_ADDR then
										DOUT <= temp_result;
										curr_op <= FETCH_CODE;
										PC <= PC + 1;
									
									end if;
								
								when DEC =>
									
									if curr_op = FETCH_FROM_ADDR then
										temp <= DIN;
										sum := unsigned('0' & DIN) - to_unsigned(1, 8);
										temp_result <= std_logic_vector(sum(7 downto 0));
										curr_op <= DUMMY_WRITE;
									
									elsif curr_op = DUMMY_WRITE then
										DOUT <= temp;
										
										if temp_result = "00000000" then
											P(1) <= '1';
										else
											P(1) <= '0';
										end if;
										P(7) <= temp_result(7);
										
										DOUT <= temp;
										curr_op <= WRITE_TO_ADDR;
									
									elsif curr_op = WRITE_TO_ADDR then
										DOUT <= temp_result;
										curr_op <= FETCH_CODE;
										PC <= PC + 1;
									
									end if;
								
								when others =>
									PC <= PC;
							
							end case;
						
						end if;
						
					when I_ZERO_PAGE_X =>
						AD1 <= '0';
					when I_ZERO_PAGE_Y =>
						AD1 <= '0';
					when ABSOLUTE =>
						AD1 <= '0';
					when I_ABS_X =>
						AD1 <= '0';
					when I_ABS_Y =>
						AD1 <= '0';
					when INDIRECT =>
						AD1 <= '0';
					when IMPLIED =>
						
						case IR is
						
							when SEC =>
								P(0) <= '1';
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							
							when CLC =>
								P(0) <= '0';
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							
							when NOP =>
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							
							when TAX =>
								X <= A;
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							
							when TAY =>
								Y <= A;
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							
							when TXA =>
								A <= X;
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
							
							when TYA =>
								A <= Y;
								curr_op <= FETCH_CODE;
								PC <= PC + 1;
								
							when others =>
								PC <= PC;
								curr_op <= FETCH_CODE;
						
						end case;
						
					when ACCUMALATOR =>
						AD1 <= '0';
					when REL =>
						AD1 <= '0';
					when I_INDIRECT =>
						AD1 <= '0';
					when INDIRECT_I =>
						AD1 <= '0';
					
				
				end case;
			
			end if;
			
			
				
		end if;
	
	end process;
	
	ADDR <= address;
	
	RAM_ENABLE <=  '1' when address < x"2000" else
						'0';
	
	A_reg <= A;
	X_reg <= X;
	Y_reg <= Y;
	status <= P;
	
end processor;

