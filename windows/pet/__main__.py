from __future__ import annotations

import argparse
import sys
import traceback

from .overlay import render_snapshot, run


def main() -> None:
    parser = argparse.ArgumentParser(add_help=True)
    parser.add_argument("--snapshot", help="Render one frame to a PNG and exit")
    parser.add_argument("--mode", default="idle", choices=("idle", "drummer", "guitarist", "keyboardist", "singer", "ensemble"))
    args, _unknown = parser.parse_known_args()
    if args.snapshot:
        try:
            render_snapshot(args.snapshot, args.mode)
        except Exception:
            # Windowed builds have no console, so keep the failure next to the snapshot.
            with open(args.snapshot + ".log", "w", encoding="utf-8") as log:
                traceback.print_exc(file=log)
            raise
        return
    run()


if __name__ == "__main__":
    main()
