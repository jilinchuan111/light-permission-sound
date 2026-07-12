from pathlib import Path
import subprocess
import time
from typing import Callable


ROOT = Path(__file__).resolve().parents[1]
QUEUE_DIR = ROOT / "runtime" / "queue"
SOUND = Path("/System/Library/Sounds/Ping.aiff")


def play_sound(path: Path) -> None:
    subprocess.run(["/usr/bin/afplay", str(path)], check=True)


def process_pending(
    queue_dir: Path,
    play: Callable[[Path], None] = play_sound,
    sound: Path = SOUND,
) -> int:
    triggers = sorted(
        path for path in queue_dir.glob("permission-*") if path.is_file()
    )
    if not triggers:
        return 0
    play(sound)
    for trigger in triggers:
        trigger.unlink(missing_ok=True)
    return len(triggers)


def main() -> None:
    QUEUE_DIR.mkdir(parents=True, exist_ok=True)
    while True:
        process_pending(QUEUE_DIR)
        time.sleep(0.1)


if __name__ == "__main__":
    main()
