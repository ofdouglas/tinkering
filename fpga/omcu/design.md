# FERA - Fused Embedded RISC Architecture
(working title)

16/32-bit instruction set architecture for microcontrollers. 
- datapath / word size = 32 bits
- most common instructions use 16-bit encoding

## CPU Registers

The Core Registers and Stack Cache are banked, likely 3 banks (TBD):
- User mode bank
- Interrupt mode bank
- Kernel mode bank

On exception entry / exit, hardware automatically switches to the correct bank.
Note that even PC is banked.

### Core Registers

* Zero (constant)
* 14 GPRs
* ACC
* PC
* SP
* RA
* PSR

#### GPRs and instruction register index bit width
- Most instructions can access all 16
- Some constrained instructions have 3-bit register indices:
  - `LowerType`: Some fields can only address {a0-a3, t0-t3}
  - `UpperType`: Some fields can only address {a4-a7, t4,t6}*

### Stack Cache (Registers)

* 16 words (64B total)
* `push` and `pop` access the CPU's stack cache registers
* HW automatically manages reads/writes to SRAM
  - Drain in FIFO order
  - Low bus priority drain when >= 1/2 full
  - High bus priority drain when >= 3/4 full
  - High bus priority fill when CPU is blocked on a `pop`

### Special Registers

TBD


# 16-bit Instruction Formats

## ALU and Accumulator Instructions

#### LoadAccImm16 Type
- imm10   : 10
- opcode  : 6*

func2 = decode(opcode);
acc = func2(imm10);

func2: {ZeroExtend, SignExtend, OR, Shift}
* ZeroExtend:   acc = {22b'0, imm10}
* SignExtend:   acc = {22b'imm[9], imm10[8:0]}
* OR:           acc = {acc[31:10], (acc[9:0] | imm10)}
* Shift:        shamt = ((imm10[9:8] + 1) << 1); acc = imm10[7:0] << shamt;

#### Alu16_AccReg Type
- regA   : 4
- func1  : 1
- imm5   : 5
- opcode : 6*

dir = decode(opcode)
if dir:
  regA = acc op func1(regA, imm5);
  acc = regA;
else:
  acc = acc op func1(regA, imm5);

func1: {SLL, SRL} // TODO: SRA?
  return SLL ? (regA << imm5) : (regA >> imm5);

#### Alu16_AccImm Type
- regA   : 4
- imm6   : 6
- opcode : 6*

regA = acc op imm6;
acc = regA;

#### Alu16_Register Type
- regA   : 4
- regB   : 4
- rdsel  : 1
- opcode : 7*

if rdsel:
  regB+1 = A op B
  acc = regB+1;
else:
  regA = A op B
  acc = regA;


## Control Flow Instructions

#### Branch16_PsrFlags Type
- imm12  : 10*
- opcode : 6*

PC = psrFlagCondition(opcode) ? (PC + (signExtend(imm10) << 1)) : (PC + 2)

#### Return16_RegCmp_ImmValue Type
- regA   : 3
- regB   : 3
- imm4   : 4
- opcode : 6*

if condition(opcode, regA, regB): a0 = imm4; PC = RA; RA = pop

#### Return16_AccCmp_ImmValue Type
- regB   : 4
- imm6   : 6
- opcode : 6*

if condition(opcode, acc, regB): a0 = imm6; PC = RA; RA = pop

#### Return16_RegCmp_RegVal Type
- regA   : 3
- regB   : 3
- regR   : 4
- opcode : 6*

if condition(opcode, regA, regB): a0 = regR; PC = RA; RA = pop

#### Return16_AccCmp_RegVal Type
- regB   : 4
- regR   : 4
- func2  : 2
- opcode : 6*

if condition(opcode, func2, acc, regB): a0 = regR; PC = RA; RA = pop

#### Call16_Register Type
- regA   : 4
- setarg : 1
- imm5   : 5
- opcode : 6*

push RA; RA = (PC + 2); PC = regA; a0 = setarg ? imm5 : a0;

#### System16_Imm Type 
- imm8   : 8
- func2  : 2
- opcode : 6*

func2 = {Syscall, Atomic, TBD, TBD}
* Syscall:  a0 = imm8; bank.select(kernel);             ** TODO: data transfer between banks!
* Atomic:   mask IRQ for max(imm8, kMaxMaskCyc) cycles

#### System16_Reg Type 
- rA     : 4
- func6  : 6
- opcode : 6*

func6 = {RDTIME64, ISB, DSB, ...}
sideEffects(func6);
optionally:
  ra = result(func6)


## Memory Instructions

#### Stack16 Type
- regD   : 4
- unused : 3
- func3  : 3
- opcode : 6*

#### Memory16_AccData_ImmOffset Type
- regB   : 4
- imm6   : 6
- opcode : 6*

O = signExtend(imm6) << opcode.stride ? 1 : 0
(Data, Base, Offset): mem[B + O] = acc  OR  acc = mem[B + O]

#### Memory16_AccData_RegOffset Type
- regB   : 4
- regO   : 4
- stride : 2
- opcode : 6*

O = regO << stride  /* stride is in {0,1,2,3} */
(Data, Base, Offset): mem[B + O] = acc  OR  acc = mem[B + O]

#### Memory16_RegData_AccOffset Type
- regB   : 4
- regD   : 4
- stride : 2
- opcode : 6*

O = acc << stride  /* stride is in {0,1,2,3} */
(Data, Base, Offset): mem[B + O] = regD  OR  regD = mem[B + O]

fun2: TBD

#### Memory16_RegData_ImmOffset Type****
- regD   : 4
- regB   : 3
- imm3   : 3
- opcode : 6*

O = imm3 << opcode.stride ? 1 : 0
(Data, Base, Offset): mem[B + O] = D  OR  D = mem[B + O]

#### Memory16_RegData_RegOffset Type
- regD   : 4
- regB   : 3
- regO   : 3
- opcode : 6*

(Data, Base, Offset): mem[B + O] = D  OR  D = mem[B + O]





# 32-bit Instruction Formats

#### LoadUpperImmediate Type
- imm20  : 20
- opcode : 8*


#### Alu32_Immediate Type
- regA   : 4
- regB   : 4
- imm12  : 12
- opcode : 12*

A = B op imm12

TODO: support A = B + C + imm12?

#### Branch32 Type
- regA   : 4
- regB   : 4
- imm12  : 12
- opcode : 12*

PC = comparison(opcode, regA, regB) ? (PC + (imm12 << 1)) : (PC + 2)

#### Memory32_Immediate Type
- regD   : 4
- regB   : 4
- imm12  : 12
- opcode : 12*

(Data, Base, ImmOffset): mem[B + imm12] = D  OR  D = mem[B + imm12]

#### Memory32_Register Type
- regD   : 4
- regB   : 4
- regO   : 4
- opcode : 20*

(Data, Base, Offset): mem[B + O] = D  OR  D = mem[B + O]

