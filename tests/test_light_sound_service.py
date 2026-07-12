import unittest
from pathlib import Path
from tempfile import TemporaryDirectory


class LightSoundServiceTests(unittest.TestCase):
    def setUp(self):
        self.temp = TemporaryDirectory()
        self.queue = Path(self.temp.name) / "queue"
        self.queue.mkdir()
        self.sound = Path("/System/Library/Sounds/Ping.aiff")

    def tearDown(self):
        self.temp.cleanup()

    def test_multiple_triggers_play_once(self):
        from scripts.light_sound_service import process_pending

        for number in range(3):
            (self.queue / f"permission-{number}").touch()
        calls = []

        count = process_pending(self.queue, calls.append, self.sound)

        self.assertEqual(count, 3)
        self.assertEqual(calls, [self.sound])
        self.assertEqual(list(self.queue.iterdir()), [])

    def test_single_trigger_plays_once(self):
        from scripts.light_sound_service import process_pending

        (self.queue / "permission-one").touch()
        calls = []

        count = process_pending(self.queue, calls.append, self.sound)

        self.assertEqual(count, 1)
        self.assertEqual(calls, [self.sound])

    def test_empty_queue_does_not_play(self):
        from scripts.light_sound_service import process_pending

        calls = []

        count = process_pending(self.queue, calls.append, self.sound)

        self.assertEqual(count, 0)
        self.assertEqual(calls, [])


if __name__ == "__main__":
    unittest.main()
