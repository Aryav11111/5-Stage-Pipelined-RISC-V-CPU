# Arithmetic, logic, shift, compare, LUI, and AUIPC smoke test.
lui x31, 0x10000

addi x1, x0, 5
addi x2, x0, 12
add x3, x1, x2
addi x4, x0, 17
bne x3, x4, fail

sub x5, x2, x1
addi x6, x0, 7
bne x5, x6, fail

and x7, x1, x2
addi x8, x0, 4
bne x7, x8, fail

or x9, x1, x2
addi x10, x0, 13
bne x9, x10, fail

xor x11, x1, x2
addi x12, x0, 9
bne x11, x12, fail

addi x13, x0, 1
sll x14, x1, x13
addi x15, x0, 10
bne x14, x15, fail

srli x16, x2, 2
addi x17, x0, 3
bne x16, x17, fail

addi x18, x0, -8
srai x19, x18, 1
addi x20, x0, -4
bne x19, x20, fail

addi x21, x0, -1
slt x22, x21, x0
addi x23, x0, 1
bne x22, x23, fail

sltu x24, x21, x0
bne x24, x0, fail

lui x25, 0x12345
li x26, 0x12345000
bne x25, x26, fail

auipc x27, 0
addi x28, x27, 8
jal x0, auipc_check
addi x28, x0, 0
auipc_check:
beq x28, x0, fail

pass:
addi x30, x0, 1
sw x30, 0(x31)
done:
jal x0, done

fail:
addi x30, x0, 0
sw x30, 0(x31)
jal x0, done

