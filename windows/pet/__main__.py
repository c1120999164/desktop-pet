from __future__ import annotations

import argparse
import sys

from .overlay import render_snapshot, run


def main() -> None:
    parser = argparse.ArgumentParser(add_help=True)
    parser.add_argument("--snapshot", help="Render one frame to a PNG and exit")
    parser.add_argument("--mode", default="idle", choices=("idle", "drummer", "guitarist", "keyboardist", "singer", "ensemble"))
    args, _unknown = parser.parse_known_args()
    if args.snapshot:
        render_snapshot(args.snapshot, args.mode)
        return
    run()


if __name__ == "__main__":
    main()
