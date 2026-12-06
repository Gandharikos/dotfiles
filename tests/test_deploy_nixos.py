import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "scripts/deploy-nixos.sh"


class DeployTests(unittest.TestCase):
    def deploy(self, **settings):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            for name, body in {
                "nixos-rebuild": 'printf "%s\\n" "$@" > rebuild; exit "${REBUILD_EXIT:-0}"',
                "ssh": """if [[ $1 == -q ]]; then
                  if [[ -e rebuild ]]; then
                    [[ ${AFTER_EXIT:-0} == 0 ]] || exit "$AFTER_EXIT"
                    echo "$AFTER"
                  else echo old; fi
                else printf "%s\\n" "$@" > diff; fi""",
            }.items():
                tool = root / name
                tool.write_text(f"#!{shutil.which('bash')}\n{body}\n")
                tool.chmod(0o755)
            result = subprocess.run(
                [
                    "bash",
                    SCRIPT,
                    "./my config#server",
                    "admin@server",
                    "test",
                    "--option",
                    "k",
                    "a b",
                ],
                env={
                    **os.environ,
                    "PATH": directory + ":" + os.environ["PATH"],
                    "AFTER": "new",
                    "BUILD_HOST": "",
                    **settings,
                },
                cwd=root,
                capture_output=True,
                text=True,
                timeout=10,
            )
            diff = root / "diff"
            return (
                result,
                (root / "rebuild").read_text().splitlines(),
                diff.read_text().splitlines() if diff.exists() else [],
            )

    def test_changed_closure_and_argument_forwarding(self):
        result, rebuild, diff = self.deploy(BUILD_HOST="builder")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(
            rebuild,
            [
                "test",
                "--flake",
                "./my config#server",
                "--target-host",
                "admin@server",
                "--build-host",
                "builder",
                "--use-substitutes",
                "--use-remote-sudo",
                "--log-format",
                "internal-json",
                "--option",
                "k",
                "a b",
            ],
        )
        self.assertEqual(
            diff,
            [
                "--",
                "admin@server",
                "TERM=xterm-256color",
                "nix",
                "store",
                "diff-closures",
                "old",
                "new",
            ],
        )

    def test_completed_rebuild_with_unverified_closure(self):
        for settings in ({"AFTER_EXIT": "255"}, {"AFTER": ""}):
            with self.subTest(settings=settings):
                result, rebuild, diff = self.deploy(**settings)
                self.assertEqual(result.returncode, 4)
                self.assertIn(
                    "test completed, but the active closure could not be verified", result.stderr
                )
                self.assertEqual(rebuild[0], "test")
                self.assertEqual(diff, [])

    def test_unchanged_or_failed_rebuild_skips_diff(self):
        for status in (0, 3):
            with self.subTest(status=status):
                result, rebuild, diff = self.deploy(
                    AFTER="old" if not status else "new", REBUILD_EXIT=str(status)
                )
                self.assertEqual(result.returncode, status, result.stderr)
                self.assertNotIn("--build-host", rebuild)
                self.assertEqual(diff, [])
