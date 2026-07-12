import os
import subprocess
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory


HOOK = Path(__file__).resolve().parents[1] / "scripts" / "permission-request.sh"


class PermissionHookTests(unittest.TestCase):
    def test_hook_creates_empty_anonymous_trigger(self):
        with TemporaryDirectory() as temporary:
            queue = Path(temporary)
            env = {**os.environ, "LIGHT_SOUND_QUEUE_DIR": str(queue)}
            secret = "do-not-store-this-command"

            subprocess.run(
                ["/bin/zsh", str(HOOK)],
                input=secret,
                text=True,
                env=env,
                check=True,
            )

            files = list(queue.glob("permission-*"))
            self.assertEqual(len(files), 1)
            self.assertEqual(files[0].read_bytes(), b"")
            self.assertNotIn(secret, files[0].name)


if __name__ == "__main__":
    unittest.main()
