import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "scripts/libvirt-guest.sh"


class GuestTests(unittest.TestCase):
    def run_guest(self, state, *args, agent=False):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "state").write_text(state)
            for name, body in {
                "virsh": """[[ $1 == --connect && $2 == test:///local && $4 == guest ]] || exit 9
shift 2
printf '%s\\n' "$*" >> calls
case "$1" in
  domstate) cat state ;;
  resume|start) echo running > state ;;
  qemu-agent-command) exit "$AGENT_STATUS" ;;
  shutdown) echo 'shut off' > state ;;
  dominfo|domblkinfo|domifaddr) ;;
  *) exit 9 ;;
esac""",
                "virt-viewer": """echo "viewer $*" >> calls""",
            }.items():
                tool = root / name
                tool.write_text(f"#!{shutil.which('bash')}\n{body}\n")
                tool.chmod(0o755)
            result = subprocess.run(
                ["bash", SCRIPT, "test:///local", "guest", *args],
                cwd=root,
                env={
                    **os.environ,
                    "PATH": tmp + ":" + os.environ["PATH"],
                    "AGENT_STATUS": "0" if agent else "1",
                },
                text=True,
                capture_output=True,
                timeout=5,
            )
            log = root / "calls"
            return result, log.read_text().splitlines() if log.exists() else []

    def test_open(self):
        for state, transition in [
            ("paused", ["resume guest"]),
            ("shut off", ["start guest"]),
            ("running", []),
        ]:
            with self.subTest(state=state):
                result, calls = self.run_guest(state, "open", "--full-screen")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(
                    calls,
                    [
                        "domstate guest",
                        *transition,
                        "viewer --connect test:///local --full-screen --domain-name guest",
                    ],
                )

    def test_status_is_read_only(self):
        for state in ("running", "shut off"):
            result, calls = self.run_guest(state, "status")
            self.assertEqual(result.returncode, 0, result.stderr)
            expected = [
                "domstate guest",
                "dominfo guest",
                "domblkinfo guest --all --human",
            ]
            if state == "running":
                expected.append("domifaddr guest --source lease --full")
            self.assertEqual(calls, expected)

    def test_stop(self):
        for agent in (True, False):
            result, calls = self.run_guest("paused", "stop", agent=agent)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(calls[1], "resume guest")
            self.assertEqual(
                calls[-2:],
                [
                    f"shutdown guest --mode {'agent' if agent else 'acpi'}",
                    "domstate guest",
                ],
            )

    def test_timeout_never_forces_shutdown(self):
        result, calls = self.run_guest("running", "stop", "0")
        self.assertEqual(result.returncode, 1)
        self.assertIn("not force-stopped", result.stderr)
        self.assertEqual(calls[-1], "shutdown guest --mode acpi")

    def test_invalid_timeout_rejected_before_contacting_guest(self):
        result, calls = self.run_guest("running", "stop", "-1")
        self.assertEqual(result.returncode, 2)
        self.assertEqual(calls, [])
