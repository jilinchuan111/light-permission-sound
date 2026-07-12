import plistlib
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PLIST = ROOT / "launchagent" / "com.xiaoyao.codex.light-permission-sound.plist"
INSTALLER = ROOT / "安装轻量授权提示音.command"
SERVICE = ROOT / "scripts" / "light_sound_service.py"
HOOK = (
    ROOT
    / "plugin-source"
    / "light-permission-sound"
    / "scripts"
    / "permission-request.sh"
)


class InstallAssetTests(unittest.TestCase):
    def test_launchagent_uses_system_python_and_fixed_service(self):
        with PLIST.open("rb") as handle:
            payload = plistlib.load(handle)
        arguments = payload["ProgramArguments"]
        self.assertEqual(arguments[0], "/usr/bin/python3")
        self.assertTrue(arguments[1].endswith("/scripts/light_sound_service.py"))
        self.assertTrue(payload["RunAtLoad"])
        self.assertTrue(payload["KeepAlive"])

    def test_installer_stops_old_service_before_deleting_old_project(self):
        text = INSTALLER.read_text(encoding="utf-8")
        bootout = text.index("launchctl bootout \"$DOMAIN/$OLD_SERVICE\"")
        delete = text.index('rm -rf "$OLD_ROOT"')
        self.assertLess(bootout, delete)
        self.assertIn('launchctl print "$DOMAIN/$OLD_SERVICE"', text)

    def test_runtime_assets_have_no_heavy_dependencies(self):
        combined = "\n".join(
            path.read_text(encoding="utf-8")
            for path in (PLIST, INSTALLER, SERVICE, HOOK)
        ).lower()
        for forbidden in ("pip install", "-m venv", "huggingface", "mlx_audio"):
            self.assertNotIn(forbidden, combined)
        self.assertIn("/system/library/sounds/ping.aiff", combined)

    def test_hook_and_service_share_sandbox_writable_tmp_queue(self):
        service = SERVICE.read_text(encoding="utf-8")
        hook = HOOK.read_text(encoding="utf-8")
        queue = "/private/tmp/com.xiaoyao.codex.light-permission-sound/queue"
        self.assertIn(queue, service)
        self.assertIn(queue, hook)


if __name__ == "__main__":
    unittest.main()
