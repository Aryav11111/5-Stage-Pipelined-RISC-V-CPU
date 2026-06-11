#!/usr/bin/env python3
"""Tiny RV32I assembler for the repository's directed tests."""

from __future__ import annotations

import argparse
import re
from pathlib import Path


REGS = {f"x{i}": i for i in range(32)}
REGS.update(
    {
        "zero": 0,
        "ra": 1,
        "sp": 2,
        "gp": 3,
        "tp": 4,
        "t0": 5,
        "t1": 6,
        "t2": 7,
        "s0": 8,
        "fp": 8,
        "s1": 9,
        "a0": 10,
        "a1": 11,
        "a2": 12,
        "a3": 13,
        "a4": 14,
        "a5": 15,
        "a6": 16,
        "a7": 17,
        "s2": 18,
        "s3": 19,
        "s4": 20,
        "s5": 21,
        "s6": 22,
        "s7": 23,
        "s8": 24,
        "s9": 25,
        "s10": 26,
        "s11": 27,
        "t3": 28,
        "t4": 29,
        "t5": 30,
        "t6": 31,
    }
)

R_FUNCTS = {
    "add": (0b000, 0b0000000),
    "sub": (0b000, 0b0100000),
    "sll": (0b001, 0b0000000),
    "slt": (0b010, 0b0000000),
    "sltu": (0b011, 0b0000000),
    "xor": (0b100, 0b0000000),
    "srl": (0b101, 0b0000000),
    "sra": (0b101, 0b0100000),
    "or": (0b110, 0b0000000),
    "and": (0b111, 0b0000000),
}

I_FUNCTS = {
    "addi": 0b000,
    "slti": 0b010,
    "sltiu": 0b011,
    "xori": 0b100,
    "ori": 0b110,
    "andi": 0b111,
}

SHIFTI_FUNCTS = {
    "slli": (0b001, 0b0000000),
    "srli": (0b101, 0b0000000),
    "srai": (0b101, 0b0100000),
}

LOAD_FUNCTS = {
    "lb": 0b000,
    "lh": 0b001,
    "lw": 0b010,
    "lbu": 0b100,
    "lhu": 0b101,
}

STORE_FUNCTS = {
    "sb": 0b000,
    "sh": 0b001,
    "sw": 0b010,
}

BRANCH_FUNCTS = {
    "beq": 0b000,
    "bne": 0b001,
    "blt": 0b100,
    "bge": 0b101,
    "bltu": 0b110,
    "bgeu": 0b111,
}


def parse_int(token: str) -> int:
    token = token.strip()
    return int(token, 0)


def reg(token: str) -> int:
    key = token.strip().lower()
    if key not in REGS:
        raise ValueError(f"unknown register {token}")
    return REGS[key]


def split_operands(text: str) -> list[str]:
    if not text:
        return []
    return [part.strip() for part in text.split(",")]


def strip_comment(line: str) -> str:
    line = line.split("#", 1)[0]
    line = line.split("//", 1)[0]
    return line.strip()


def parse_mem_operand(text: str) -> tuple[int, int]:
    match = re.fullmatch(r"(.+)\(([^)]+)\)", text.replace(" ", ""))
    if not match:
        raise ValueError(f"expected offset(base), got {text}")
    return parse_int(match.group(1)), reg(match.group(2))


def signed_range(value: int, bits: int) -> bool:
    return -(1 << (bits - 1)) <= value <= (1 << (bits - 1)) - 1


def check_signed(value: int, bits: int, what: str) -> int:
    if not signed_range(value, bits):
        raise ValueError(f"{what} immediate {value} does not fit in signed {bits} bits")
    return value & ((1 << bits) - 1)


def check_unsigned(value: int, bits: int, what: str) -> int:
    if not 0 <= value < (1 << bits):
        raise ValueError(f"{what} immediate {value} does not fit in unsigned {bits} bits")
    return value


def encode_r(funct7: int, rs2: int, rs1: int, funct3: int, rd: int, opcode: int = 0b0110011) -> int:
    return (funct7 << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | opcode


def encode_i(imm: int, rs1: int, funct3: int, rd: int, opcode: int) -> int:
    imm12 = check_signed(imm, 12, "I-type")
    return (imm12 << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | opcode


def encode_s(imm: int, rs2: int, rs1: int, funct3: int) -> int:
    imm12 = check_signed(imm, 12, "S-type")
    return ((imm12 >> 5) << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | ((imm12 & 0x1F) << 7) | 0b0100011


def encode_b(offset: int, rs2: int, rs1: int, funct3: int) -> int:
    if offset % 2:
        raise ValueError(f"branch offset {offset} is not halfword aligned")
    imm = check_signed(offset, 13, "B-type")
    return (
        ((imm >> 12) & 0x1) << 31
        | ((imm >> 5) & 0x3F) << 25
        | (rs2 << 20)
        | (rs1 << 15)
        | (funct3 << 12)
        | ((imm >> 1) & 0xF) << 8
        | ((imm >> 11) & 0x1) << 7
        | 0b1100011
    )


def encode_u(imm: int, rd: int, opcode: int) -> int:
    imm20 = check_unsigned(imm, 20, "U-type")
    return (imm20 << 12) | (rd << 7) | opcode


def encode_j(offset: int, rd: int) -> int:
    if offset % 2:
        raise ValueError(f"jump offset {offset} is not halfword aligned")
    imm = check_signed(offset, 21, "J-type")
    return (
        ((imm >> 20) & 0x1) << 31
        | ((imm >> 1) & 0x3FF) << 21
        | ((imm >> 11) & 0x1) << 20
        | ((imm >> 12) & 0xFF) << 12
        | (rd << 7)
        | 0b1101111
    )


def expand_pseudo(op: str, ops: list[str]) -> list[tuple[str, list[str]]]:
    if op == "nop":
        return [("addi", ["x0", "x0", "0"])]
    if op == "mv":
        return [("addi", [ops[0], ops[1], "0"])]
    if op == "j":
        return [("jal", ["x0", ops[0]])]
    if op == "li":
        rd = ops[0]
        value = parse_int(ops[1])
        if signed_range(value, 12):
            return [("addi", [rd, "x0", str(value)])]
        value &= 0xFFFF_FFFF
        hi = (value + 0x800) >> 12
        lo = value - (hi << 12)
        hi &= 0xFFFFF
        expanded = [("lui", [rd, str(hi)])]
        if lo:
            expanded.append(("addi", [rd, rd, str(lo)]))
        return expanded
    return [(op, ops)]


def parse_source(path: Path) -> list[tuple[str, list[str], int]]:
    parsed: list[tuple[str, list[str], int]] = []
    for lineno, raw in enumerate(path.read_text().splitlines(), 1):
        line = strip_comment(raw)
        if not line:
            continue
        while ":" in line:
            label, rest = line.split(":", 1)
            parsed.append(("__label__", [label.strip()], lineno))
            line = rest.strip()
            if not line:
                break
        if not line:
            continue
        parts = line.split(None, 1)
        op = parts[0].lower()
        ops = split_operands(parts[1] if len(parts) > 1 else "")
        for exp_op, exp_ops in expand_pseudo(op, ops):
            parsed.append((exp_op, exp_ops, lineno))
    return parsed


def build_labels(parsed: list[tuple[str, list[str], int]]) -> dict[str, int]:
    labels: dict[str, int] = {}
    pc = 0
    for op, ops, lineno in parsed:
        if op == "__label__":
            label = ops[0]
            if label in labels:
                raise ValueError(f"duplicate label {label} on line {lineno}")
            labels[label] = pc
        else:
            pc += 4
    return labels


def resolve_imm(token: str, labels: dict[str, int], pc: int) -> int:
    return labels[token] - pc if token in labels else parse_int(token)


def assemble_one(op: str, ops: list[str], labels: dict[str, int], pc: int, lineno: int) -> int:
    try:
        if op in R_FUNCTS:
            rd, rs1, rs2 = reg(ops[0]), reg(ops[1]), reg(ops[2])
            funct3, funct7 = R_FUNCTS[op]
            return encode_r(funct7, rs2, rs1, funct3, rd)

        if op in I_FUNCTS:
            rd, rs1, imm = reg(ops[0]), reg(ops[1]), resolve_imm(ops[2], labels, pc)
            return encode_i(imm, rs1, I_FUNCTS[op], rd, 0b0010011)

        if op in SHIFTI_FUNCTS:
            rd, rs1, shamt = reg(ops[0]), reg(ops[1]), parse_int(ops[2])
            check_unsigned(shamt, 5, "shift")
            funct3, funct7 = SHIFTI_FUNCTS[op]
            imm = (funct7 << 5) | shamt
            return ((imm & 0xFFF) << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | 0b0010011

        if op in LOAD_FUNCTS:
            rd = reg(ops[0])
            imm, rs1 = parse_mem_operand(ops[1])
            return encode_i(imm, rs1, LOAD_FUNCTS[op], rd, 0b0000011)

        if op in STORE_FUNCTS:
            rs2 = reg(ops[0])
            imm, rs1 = parse_mem_operand(ops[1])
            return encode_s(imm, rs2, rs1, STORE_FUNCTS[op])

        if op in BRANCH_FUNCTS:
            rs1, rs2 = reg(ops[0]), reg(ops[1])
            offset = labels[ops[2]] - pc if ops[2] in labels else parse_int(ops[2])
            return encode_b(offset, rs2, rs1, BRANCH_FUNCTS[op])

        if op == "jal":
            rd = reg(ops[0])
            offset = labels[ops[1]] - pc if ops[1] in labels else parse_int(ops[1])
            return encode_j(offset, rd)

        if op == "jalr":
            rd = reg(ops[0])
            imm, rs1 = parse_mem_operand(ops[1]) if len(ops) == 2 and "(" in ops[1] else (parse_int(ops[1]), reg(ops[2]))
            return encode_i(imm, rs1, 0b000, rd, 0b1100111)

        if op == "lui":
            return encode_u(parse_int(ops[1]), reg(ops[0]), 0b0110111)

        if op == "auipc":
            return encode_u(parse_int(ops[1]), reg(ops[0]), 0b0010111)

        raise ValueError(f"unknown instruction {op}")
    except (IndexError, ValueError) as exc:
        raise ValueError(f"line {lineno}: {op} {' '.join(ops)}: {exc}") from exc


def assemble(path: Path) -> list[int]:
    parsed = parse_source(path)
    labels = build_labels(parsed)
    words: list[int] = []
    pc = 0
    for op, ops, lineno in parsed:
        if op == "__label__":
            continue
        words.append(assemble_one(op, ops, labels, pc, lineno))
        pc += 4
    return words


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("-o", "--output", type=Path, required=True)
    args = parser.parse_args()

    words = assemble(args.source)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text("".join(f"{word:08x}\n" for word in words))


if __name__ == "__main__":
    main()

