# Load/store alignment and sign-extension test.
lui x31, 0x10000
addi x1, x0, 128

li x2, 0x12345678
sw x2, 0(x1)
lw x3, 0(x1)
bne x3, x2, fail

addi x4, x0, -5
sb x4, 4(x1)
lb x5, 4(x1)
bne x5, x4, fail
lbu x6, 4(x1)
addi x7, x0, 251
bne x6, x7, fail

li x8, 0x00007abc
sh x8, 8(x1)
lh x9, 8(x1)
bne x9, x8, fail
lhu x10, 8(x1)
bne x10, x8, fail

li x11, 0xffff9234
sh x11, 12(x1)
lh x12, 12(x1)
bne x12, x11, fail
li x13, 0x00009234
lhu x14, 12(x1)
bne x14, x13, fail

pass:
addi x30, x0, 1
sw x30, 0(x31)
done:
jal x0, done

fail:
addi x30, x0, 0
sw x30, 0(x31)
jal x0, done

