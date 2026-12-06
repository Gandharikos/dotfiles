import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "scripts/bootstrap-ssh-keys.sh"


@unittest.skipUnless(
    shutil.which("bash") and shutil.which("ssh-keygen"), "requires bash and ssh-keygen"
)
class BootstrapTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.home = self.root / "home"
        self.ssh = self.home / ".ssh"
        self.etc = self.root / "etc-ssh"
        self.core = self.root / "core"
        self.bin = self.root / "bin"
        self.tmp = self.root / "tmp"
        for directory in (self.ssh, self.etc, self.core, self.bin, self.tmp):
            directory.mkdir(parents=True)
        self.keys = {}
        for label, name in (("user", "id_ed25519"), ("host", "test-host")):
            key = self.root / label
            subprocess.run(
                ["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-f", str(key)],
                check=True,
                capture_output=True,
            )
            self.keys[label] = key
            (self.core / f"{name}.pub").write_bytes(key.with_suffix(".pub").read_bytes())
            (self.core / f"{name}.yaml").write_text("fixture: not a real encrypted secret\n")
        self.destinations = (
            self.etc / "ssh_host_ed25519_key",
            self.etc / "ssh_host_ed25519_key.pub",
        )
        for path in self.destinations:
            path.write_text("previous " + path.name)
        self.previous = {path: path.read_bytes() for path in self.destinations}
        self.personal = self.ssh / "id_ed25519"
        self.personal.write_bytes(b"independent pre-existing login key")
        self.calls = self.root / "calls.jsonl"
        self.env = {
            **os.environ,
            "PATH": str(self.bin) + os.pathsep + os.environ["PATH"],
            "HOME": str(self.home),
            "TMPDIR": str(self.tmp),
            "TEST_ROOT": str(self.root),
            "TEST_CALLS": str(self.calls),
        }
        for name, body in {
            "sops": """
args = sys.argv[1:]
assert args[:3] == ['-d', '--extract', '["data"]']
assert Path(args[3]).name == 'test-host.yaml'
sys.stdout.write((root / 'host').read_text())
if os.environ.get('TEST_DECRYPT_FAIL'):
    sys.exit(1)
""",
            "sudo": """
args = sys.argv[1:]
with open(os.environ['TEST_CALLS'], 'a') as log:
    log.write(json.dumps(args) + '\\n')
if args == ['-v']:
    sys.exit(int(os.environ.get('TEST_SUDO_FAIL', '0')))
if args[0] == 'install' and '-m' in args and '600' in args and os.environ.get('TEST_INSTALL_FAIL'):
    sys.exit(1)
args = [str(root / 'etc-ssh') + arg[len('/etc/ssh'):] if arg.startswith('/etc/ssh') else arg for arg in args]
sys.exit(subprocess.run(args, check=False).returncode)
""",
            "ssh": """
args = sys.argv[1:]
with open(os.environ['TEST_CALLS'], 'a') as log:
    log.write(json.dumps(args) + '\\n')
assert 'johnson@example.test' in args
if args[-1].startswith('mktemp '):
    print('/tmp/garden-hostkey.abc12345')
""",
            "scp": """
args = sys.argv[1:]
assert args[-1] == 'johnson@example.test:/tmp/garden-hostkey.abc12345/'
assert [Path(p).name for p in args[1:-1]] == ['host-key', 'host-key.pub']
assert Path(args[1]).read_bytes() == (root / 'host').read_bytes()
with open(os.environ['TEST_CALLS'], 'a') as log:
    log.write(json.dumps(['scp', *args]) + '\\n')
""",
        }.items():
            wrapper = self.bin / name
            wrapper.write_text(
                f"#!{sys.executable}\n"
                "import json, os, subprocess, sys\nfrom pathlib import Path\n"
                "root = Path(os.environ['TEST_ROOT'])\n" + body
            )
            wrapper.chmod(0o755)

    def run_bootstrap(self, host="test-host", *extra):
        return subprocess.run(
            ["bash", str(SCRIPT), str(self.core), host, *extra],
            env=self.env,
            capture_output=True,
            text=True,
            timeout=20,
            check=False,
        )

    def assert_preserved(self, result):
        self.assertEqual(self.personal.read_bytes(), b"independent pre-existing login key")
        self.assertNotEqual(result.returncode, 0)
        for path, content in self.previous.items():
            self.assertEqual(path.read_bytes(), content)
        self.assertEqual(list(self.tmp.iterdir()), [])
        self.assertEqual(list(self.ssh.glob(".id_ed25519.*")), [])
        self.assertEqual(list(self.etc.glob(".bootstrap-ssh.*")), [])

    def test_decryption_failure_preserves_all_existing_keys(self):
        self.env["TEST_DECRYPT_FAIL"] = "1"
        self.assert_preserved(self.run_bootstrap())
        self.assertFalse(self.calls.exists())

    def test_invalid_private_key_preserves_existing_keys(self):
        self.keys["host"].write_text("not an SSH key")
        self.assert_preserved(self.run_bootstrap())
        self.assertFalse(self.calls.exists())

    def test_public_key_mismatch_preserves_existing_keys(self):
        (self.core / "test-host.pub").write_bytes((self.core / "id_ed25519.pub").read_bytes())
        self.assert_preserved(self.run_bootstrap())
        self.assertFalse(self.calls.exists())

    def test_missing_public_key_preserves_existing_keys(self):
        (self.core / "test-host.pub").unlink()
        self.assert_preserved(self.run_bootstrap())
        self.assertFalse(self.calls.exists())

    def test_sudo_failure_preserves_existing_keys(self):
        self.env["TEST_SUDO_FAIL"] = "1"
        self.assert_preserved(self.run_bootstrap())

    def test_staging_failure_preserves_existing_keys(self):
        self.env["TEST_INSTALL_FAIL"] = "1"
        self.assert_preserved(self.run_bootstrap())

    def test_invalid_host_is_rejected_before_decryption(self):
        self.assert_preserved(self.run_bootstrap("../other-host"))
        self.assert_preserved(self.run_bootstrap("id_ed25519"))
        self.assertFalse(self.calls.exists())

    def test_invalid_remote_never_falls_back_to_local_install(self):
        self.env["TEST_DECRYPT_FAIL"] = "1"
        for target in ("", "johnson@", "-oProxyCommand=bad"):
            with self.subTest(target=target):
                result = self.run_bootstrap("test-host", target)
                self.assertEqual(result.returncode, 2)
                self.assert_preserved(result)
                self.assertFalse(self.calls.exists())

    def test_remote_transfers_only_the_validated_host_pair(self):
        (self.core / "id_ed25519.yaml").unlink()
        result = self.run_bootstrap("test-host", "johnson@example.test")
        self.assertEqual(result.returncode, 0, result.stderr)
        calls = self.calls.read_text()
        self.assertIn('"scp"', calls)
        self.assertIn("/etc/ssh/ssh_host_ed25519_key", calls)
        self.assertNotIn("~/.ssh", calls)
        self.assertNotIn("id_ed25519", calls)
        self.assertEqual(self.personal.read_bytes(), b"independent pre-existing login key")

    def test_success_uses_atomic_replacement_and_private_permissions(self):
        # Open descriptors keep the old inode only if the file is renamed, not truncated.
        descriptors = [path.open("rb") for path in self.destinations]
        for descriptor in descriptors:
            self.addCleanup(descriptor.close)
        result = self.run_bootstrap()
        self.assertEqual(result.returncode, 0, result.stderr)
        expected = [
            self.keys["host"].read_bytes(),
            (self.core / "test-host.pub").read_bytes(),
        ]
        for path, content, descriptor, mode in zip(
            self.destinations, expected, descriptors, (0o600, 0o644), strict=True
        ):
            self.assertEqual(path.read_bytes(), content)
            self.assertEqual(descriptor.read(), self.previous[path])
            self.assertEqual(path.stat().st_mode & 0o777, mode)
        self.assertEqual(self.personal.read_bytes(), b"independent pre-existing login key")
        self.assertEqual(list(self.tmp.iterdir()), [])
        self.assertEqual(list(self.ssh.glob(".id_ed25519.*")), [])
        self.assertEqual(list(self.etc.glob(".bootstrap-ssh.*")), [])
        for label in ("user", "host"):
            self.assertNotIn(self.keys[label].read_text(), result.stdout + result.stderr)
        calls = [json.loads(line) for line in self.calls.read_text().splitlines()]
        self.assertFalse(any(call[0] in ("systemctl", "service") for call in calls))


if __name__ == "__main__":
    unittest.main()
