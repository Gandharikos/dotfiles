import re
import shutil
import subprocess
import unittest
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]
DOC_EXTENSIONS = {".md", ".mdx", ".mdc", ".markdown", ".rst", ".adoc"}
ROOT_CONTEXT = Path("AGENTS.md")
MAX_CONTEXT_BYTES = 512
KEY_REFERENCE = Path("secrets/johnson/core/keys")
ENCRYPTED = re.compile(r"ENC\[AES256_GCM,data:[^\]\n]*\]")


def project_files():
    # Flake checks receive the tracked source without a .git directory.
    if (ROOT / ".git").exists() and shutil.which("git"):
        entries = subprocess.check_output(["git", "ls-files", "-z"], cwd=ROOT)
        paths = [Path(name) for name in entries.decode().split("\0") if name]
        return [p for p in paths if (ROOT / p).is_file() or (ROOT / p).is_symlink()]
    return [p.relative_to(ROOT) for p in ROOT.rglob("*") if p.is_file()]


def is_document_location(path):
    return (
        path.parts[0] == "docs"
        or path == ROOT_CONTEXT
        or (path.parts[0] == "templates" and path.name == "README.md")
        or path.parent == KEY_REFERENCE
    )


class UniqueKeysLoader(yaml.SafeLoader):
    def construct_mapping(self, node, deep=False):
        keys = [self.construct_object(key, deep=deep) for key, _ in node.value]
        if len(set(keys)) != len(keys):
            raise ValueError("duplicate key")
        return super().construct_mapping(node, deep)


def encrypted_leaves(value):
    if isinstance(value, dict):
        return all(encrypted_leaves(item) for item in value.values())
    if isinstance(value, list):
        return all(encrypted_leaves(item) for item in value)
    return isinstance(value, str) and ENCRYPTED.fullmatch(value) is not None


def encrypted_sops_document(text):
    # This is a structural guard, not a decryption or MAC verification.
    try:
        document = yaml.load(text, Loader=UniqueKeysLoader)
    except (ValueError, TypeError, yaml.YAMLError):
        return False
    if not isinstance(document, dict):
        return False
    envelope = document.pop("sops", None)
    return (
        bool(document)
        and isinstance(envelope, dict)
        and isinstance(envelope.get("mac"), str)
        and ENCRYPTED.fullmatch(envelope["mac"]) is not None
        and encrypted_leaves(document)
    )


class RepositoryPolicyTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.files = project_files()

    def test_docs_live_in_the_documentation_tree(self):
        misplaced = [
            str(path)
            for path in self.files
            if path.suffix.lower() in DOC_EXTENSIONS and not is_document_location(path)
        ]
        self.assertEqual(misplaced, [], "move documentation into docs/")

    def test_automatically_loaded_context_stays_small(self):
        self.assertIn(ROOT_CONTEXT, self.files)
        self.assertLessEqual((ROOT / ROOT_CONTEXT).stat().st_size, MAX_CONTEXT_BYTES)
        extra = [
            str(path)
            for path in self.files
            if path != ROOT_CONTEXT
            and path.name.lower() in {"agents.md", "claude.md", "gemini.md", "skill.md", ".cursorrules"}
        ]
        self.assertEqual(extra, [], "review new automatically loaded context before adding it")

    def test_sops_payloads_are_encrypted(self):
        for path in self.files:
            if path.parts[0] != "secrets" or path.suffix.lower() not in {
                ".yaml", ".yml", ".json"
            }:
                continue
            with self.subTest(path=str(path)):
                full_path = ROOT / path
                self.assertTrue(
                    not full_path.is_symlink()
                    and encrypted_sops_document(full_path.read_text()),
                    "expected a SOPS envelope and encrypted payload values",
                )

    def test_envelope_cannot_hide_plaintext_or_duplicate_keys(self):
        tag = "ENC[AES256_GCM,data:fixture,iv:fixture,tag:fixture,type:str]"
        trailer = f"sops:\n  mac: {tag}\n"
        self.assertTrue(encrypted_sops_document(f"service:\n  - {tag}\n{trailer}"))
        self.assertFalse(encrypted_sops_document(f"service: plaintext\n{trailer}"))
        self.assertFalse(encrypted_sops_document(f"service: plaintext\nservice: {tag}\n{trailer}"))
        self.assertFalse(encrypted_sops_document(f"service: {tag}\n"))
