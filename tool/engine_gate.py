"""Ask the engine's own version gate whether SDK version headers turn features on.

Imports ``client_version`` from a voqal-engine checkout and runs every public
``supports_*`` gate on each header given. Used by ``tool/check_release.sh``
before a tag, so the wrapper's version string is proven against the real
engine code rather than a copy of it.

Usage:
    python3 tool/engine_gate.py --engine <engine-dir> --floor 2.3.6 \
        --expect-pass 'flutter-2.3.6/ios-2.3.6' --expect-fail 'flutter-2.3.6/ios-2.3.5'

Exits 0 when every --expect-pass header clears every gate and the floor, and
every --expect-fail header is below the floor; 1 otherwise.
"""
from __future__ import annotations

import argparse
import importlib
import sys
from pathlib import Path
from types import ModuleType
from typing import Callable

GatePredicate = Callable[[str], bool]


def load_client_version(engine_dir: Path) -> ModuleType:
    """Import ``client_version`` from ``engine_dir``.

    Raises:
        FileNotFoundError: ``engine_dir`` has no ``client_version.py``.
    """
    module_path = engine_dir / "client_version.py"
    if not module_path.is_file():
        raise FileNotFoundError(
            f"{module_path} not found: pass --engine <voqal-engine checkout that has the 2.3.6 gate>"
        )
    sys.path.insert(0, str(engine_dir))
    return importlib.import_module("client_version")


def collect_gates(module: ModuleType) -> dict[str, GatePredicate]:
    """Every public ``supports_*`` predicate the engine defines, by name."""
    return {
        name: value
        for name, value in vars(module).items()
        if name.startswith("supports_") and callable(value)
    }


def parse_floor(text: str) -> tuple[int, int, int]:
    """``"2.3.6"`` -> ``(2, 3, 6)``.

    Raises:
        ValueError: ``text`` is not three dot-separated integers.
    """
    parts = text.split(".")
    if len(parts) != 3 or not all(part.isdigit() for part in parts):
        raise ValueError(f"--floor must look like 2.3.6, got {text!r}")
    return int(parts[0]), int(parts[1]), int(parts[2])


def check_passing_header(module: ModuleType, header: str, floor: tuple[int, int, int]) -> list[str]:
    """Failures for a header that must clear the floor and every gate (empty when it does)."""
    failures = [] if module._clears_floor(header, floor) else [f"{header!r} is below the {floor} floor"]
    for name, gate in collect_gates(module).items():
        if not gate(header):
            failures.append(f"{header!r} fails {name}")
    return failures


def check_failing_header(module: ModuleType, header: str, floor: tuple[int, int, int]) -> list[str]:
    """Failures for a header that must stay below the floor (empty when it does)."""
    return [f"{header!r} unexpectedly clears the {floor} floor"] if module._clears_floor(header, floor) else []


def main() -> int:
    """Run the checks the command line asks for and print one line per header."""
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--engine", type=Path, required=True)
    parser.add_argument("--floor", required=True)
    parser.add_argument("--expect-pass", action="append", default=[])
    parser.add_argument("--expect-fail", action="append", default=[])
    args = parser.parse_args()
    if not args.expect_pass:
        parser.error("give at least one --expect-pass header")

    module = load_client_version(args.engine)
    floor = parse_floor(args.floor)
    print(f"engine gates: {', '.join(sorted(collect_gates(module)))}")
    failures: list[str] = []
    for header in args.expect_pass:
        failures += check_passing_header(module, header, floor)
        print(f"expect pass  {header}")
    for header in args.expect_fail:
        failures += check_failing_header(module, header, floor)
        print(f"expect fail  {header}")
    for failure in failures:
        print(f"FAIL: {failure}", file=sys.stderr)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
