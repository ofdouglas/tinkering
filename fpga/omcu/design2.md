# FERA - Fused Embedded RISC Architecture
(working title)

16/32-bit instruction set architecture for microcontrollers. 
- datapath / word size = 32 bits
- most common instructions use 16-bit encoding
- 64-bit ACC register:
  - Upper 32 bits can't be used as input to any expresion involving ACC
  - Use the upper bits for DSP accumulation, followed by a 64-bit move to normal registers.
  - Upper 32 bits are cleared by normal (non-DSP) instructions on ACC
- Fused 64-bit instructions on even 32:32 bit register pairs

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
* ACR

rB+1 = rA + rB	
if `rdsel` == 1, ACC gets result instead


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

#### LoadRegImm16 Type
- imm10   : 10
- opcode  : 6*

func1 = decode(opcode) : {ZeroExtend, SignExtend};
* ZeroExtend:   acc = {22b'0, imm10}
* SignExtend:   acc = {22b'imm10[9], imm10[8:0]}

#### Alu16_AccReg Type ✅
- regA   : 3
- shift  : 1
- imm5   : 5
- opcode : 7*

dir = decode(opcode)
if dir:
  regA = acc op shift(regA, imm5);
  acc = regA;
else:
  acc = acc op shift(regA, imm5);

shift: {SLL, SRL}
  case SLL: (regA << imm5);
  case SRL: (regA >> imm5);

#### Alu16_RegReg Type ✅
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


#### Alu16_MultDiv_Reg Type 
- regA   : 3
- regB   : 3
- regR   : 3
- opcode : 7*

op : {*, /, %, signed/unsigned}
R = A op B;


#### Alu16_DSP_Reg Type  ✅
- regA   : 4
- regB   : 4
- opcode : 8*

DSP / Accumulation Operations:
  ACC = ACC + (A * B);
  ACC = saturate((ACC + A), B); update PSR.saturation;
  ACC = saturate((ACC - A), B); update PSR.saturation;

DSP 64-bit Operations:            (A and B must be even)
  reg[A+1:A] = reg[B+1:B];
  ACC = reg[A+1:A] + reg[B+1:B];



## Control Flow Instructions

#### Loop16 Type ✅
- cycles  : 6
- cylen   : 4
- opcode  : 6*

#### Call16_Register Type ✅
- regA   : 4
- imm5   : 5
- opcode : 7*

setarg = decode(opcode)
push RA; RA = (PC + 2); PC = regA; a0 = setarg ? imm5 : a0;

#### Branch16_PsrFlags Type ✅
- imm9   : 9*
- opcode : 7*

PC = psrFlagCondition(opcode) ? (PC + (signExtend(imm9) << 1)) : (PC + 2)

#### Predicate16_AccCmpReg Type
- regB   : 4
- len_T  : 2
- len_F  : 2
- opcode : 7*

PSR.P = condition(opcode, ACC, regB) ? 1 : 0;

#### Predicate16_AccCmpImm Type
- imm4   : 4
- mask   : 4
- opcode : 7*

PSR.P = condition(opcode, ACC, (1 << imm4)) ? 1 : 0;

#### Return16_AccCmp_RegVal Type
- regB   : 4
- regR   : 4
- opcode : 8*

if condition(opcode, acc, regB): a0 = regR; PC = RA; RA = pop

#### Return16_AccCmp_ImmValue Type
- regB   : 4
- imm5   : 5
- opcode : 7*

if condition(opcode, acc, regB): a0 = signExtend(imm5); PC = RA; RA = pop

#### Return16_RegCmp_ImmValue Type
- regA   : 3
- regB   : 3
- imm3   : 3
- opcode : 7*

if condition(opcode, regA, regB): a0 = signExtend(imm3); PC = RA; RA = pop



## System Instructions

#### System16_Imm Type 
- imm8   : 8
- opcode : 8*

Example operations:
* Syscall:  a0 = imm8; bank.select(kernel);             ** TODO: data transfer between banks!
* Atomic:   mask IRQ for max(imm8, kMaxMaskCyc) cycles

#### System16_Reg Type 
- rA     : 4
- func4  : 4
- opcode : 8*

func4 = {RDTIME64, ISB, DSB, ...}
sideEffects(func4);
optionally:
  ra = result(func4)

also... {pred_eq, pred_ne, pred_lt, pred_gt... pred_bis, pred_bic}
PSR.P = condition(ACC, rA);



## Memory Instructions

#### Stack16 Type 
- regD    : 4
- numData : 3
- opcode  : 8*

if (opcode == PUSH):
  for (i = 0; i < (numData + 1); i++):
    push(reg[D + i])
else
  ... (pop to registers)


#### Memory16_AccData_RegOffset Type (regO can be ACC)
- regB   : 3
- regO   : 4
- stride : 2
- opcode : 7*

O = regO << stride  /* stride is in {0,1,2,3} */
(Data, Base, Offset): mem[B + O] = acc  OR  acc = mem[B + O]

#### Memory16_RegData_SrcDest Type
- regB   : 3
- regD   : 3
- sz_lg2 : 2
- opcode : 8*

O = SRC/DST << stride  /* stride is in {0,1,2,3} */
(Data, Base, Offset): mem[B + O] = regD  OR  regD = mem[B + O]

#### Memory16_RegData_AccOffset Type
- regB   : 3
- regD   : 3
- sz_lg2 : 2
- opcode : 8*

O = acc << sz_lg2;  /* sz_lg2 is in {0,1,2} */
(Data, Base, Offset): mem[B + O] = regD  OR  regD = mem[B + O];
ACC = isIncrement(opcode) ? ACC + 1 : ACC - 1;

#### Memory16_RegData_RegOffset Type
- regD   : 3
- regB   : 3
- regO   : 3
- opcode : 7*

(Data, Base, Offset): mem[B + O] = regD  OR  regD = mem[B + O]

size : 2 {b,h,w,d}
incr : 2 {-1,0,+1}
op   : 1 {load, store}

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

