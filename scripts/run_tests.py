#!/usr/bin/env python3
"""Build the Verilator testbench and run all directed programs."""

from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
BUILD_DIR = ROOT / "build" / "verilator"
SIM_NAME = "rv32i_sim.exe" if sys.platform.startswith("win") else "rv32i_sim"

RTL_FILES = [
    ROOT / "rtl" / "rv32i_pkg.sv",
    ROOT / "rtl" / "alu.sv",
    ROOT / "rtl" / "alu_control.sv",
    ROOT / "rtl" / "branch_unit.sv",
    ROOT / "rtl" / "control_unit.sv",
    ROOT / "rtl" / "forwarding_unit.sv",
    ROOT / "rtl" / "hazard_unit.sv",
    ROOT / "rtl" / "imm_gen.sv",
    ROOT / "rtl" / "reg_file.sv",
    ROOT / "rtl" / "riscv_core.sv",
    ROOT / "tb" / "tb_riscv_core.sv",
]


def run(cmd: list[str], cwd: Path = ROOT) -> None:
    print("+", " ".join(str(part) for part in cmd))
    subprocess.run(cmd, cwd=cwd, check=True)


def assemble_tests() -> list[Path]:
    asm_files = sorted((ROOT / "tests" / "asm").glob("*.S"))
    hex_files: list[Path] = []
    for asm in asm_files:
        hex_path = ROOT / "tests" / "hex" / f"{asm.stem}.hex"
        run([sys.executable, "tools/assemble.py", str(asm.relative_to(ROOT)), "-o", str(hex_path.relative_to(ROOT))])
        hex_files.append(hex_path)
    return hex_files


def build_sim() -> Path:
    verilator = shutil.which("verilator")
    if not verilator:
        raise SystemExit("verilator was not found on PATH; install Verilator to run the RTL simulation tests.")

    BUILD_DIR.mkdir(parents=True, exist_ok=True)
    cmd = [
        verilator,
        "--binary",
        "--timing",
        "-Wall",
        "-Wno-fatal",
        "-Irtl",
        "--top-module",
        "tb_riscv_core",
        "-Mdir",
        str(BUILD_DIR),
        "-o",
        SIM_NAME,
    ] + [str(path.relative_to(ROOT)) for path in RTL_FILES]
    run(cmd)
    return BUILD_DIR / SIM_NAME


def main() -> None:
    hex_files = assemble_tests()
    sim = build_sim()
    for hex_file in hex_files:
        run([str(sim), f"+PROGRAM={hex_file.relative_to(ROOT).as_posix()}", "+MAX_CYCLES=1000"])
    print(f"All {len(hex_files)} directed tests passed.")


if __name__ == "__main__":
    main()
