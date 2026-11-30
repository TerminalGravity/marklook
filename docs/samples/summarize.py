"""Summarize build durations from a JSON Lines event log."""
import json
import sys
from collections import Counter
from datetime import datetime


def parse(path):
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            if line.strip():
                yield json.loads(line)


def main(path: str) -> int:
    levels = Counter()
    first = last = None
    for event in parse(path):
        levels[event["level"]] += 1
        ts = datetime.fromisoformat(event["ts"].replace("Z", "+00:00"))
        first = first or ts
        last = ts
    print(f"{sum(levels.values())} events in {(last - first).seconds} s")
    for level, count in levels.most_common():
        print(f"  {level:<6} {count}")
    return 1 if levels["error"] else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
