# Forwarding, load-use stalls, store-data forwarding, and branch operand hazards.
lui x31, 0x10000

addi x1, x0, 10
addi x2, x1, 5
add x3, x2, x1
addi x4, x0, 25
bne x3, x4, fail

addi x5, x0, 128
sw x3, 0(x5)
lw x6, 0(x5)
add x7, x6, x1
addi x8, x0, 35
bne x7, x8, fail

lw x9, 0(x5)
sw x9, 4(x5)
lw x10, 4(x5)
bne x10, x3, fail

addi x11, x0, 1
addi x12, x0, 1
beq x11, x12, branch_forward_ok
jal x0, fail

branch_forward_ok:
lw x13, 0(x5)
beq x13, x3, load_branch_ok
jal x0, fail

load_branch_ok:
pass:
addi x30, x0, 1
sw x30, 0(x31)
done:
jal x0, done

fail:
addi x30, x0, 0
sw x30, 0(x31)
jal x0, done

