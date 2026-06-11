# Branch and jump redirect flushing test.
lui x31, 0x10000

addi x1, x0, 0
addi x2, x0, 5
beq x1, x0, branch_taken
addi x2, x2, 100

branch_taken:
addi x3, x0, 5
bne x2, x3, fail

addi x4, x0, -3
addi x5, x0, 2
blt x4, x5, signed_ok
jal x0, fail

signed_ok:
bltu x5, x4, unsigned_ok
jal x0, fail

unsigned_ok:
jal x6, jal_target
after_jal:
addi x7, x0, 7
jal x0, jump_check

jal_target:
addi x7, x0, 3
jalr x0, 0(x6)
addi x7, x7, 100

jump_check:
addi x8, x0, 7
bne x7, x8, fail

pass:
addi x30, x0, 1
sw x30, 0(x31)
done:
jal x0, done

fail:
addi x30, x0, 0
sw x30, 0(x31)
jal x0, done

