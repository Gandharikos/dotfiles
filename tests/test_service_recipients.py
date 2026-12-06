import re
import unittest
from pathlib import Path

try:
    import yaml
except ImportError:
    raise unittest.SkipTest("SOPS recipient checks require PyYAML") from None


ROOT = Path(__file__).resolve().parents[1]
SERVICES = ROOT / "secrets/services"


class ServiceRecipients(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        policy = (ROOT / ".sops.yaml").read_text()
        cls.rules = yaml.safe_load(policy)["creation_rules"]
        cls.keys = {
            event.anchor: event.value
            for event in yaml.parse(policy)
            if isinstance(event, yaml.events.ScalarEvent) and event.anchor
        }

    def expected_hosts(self, name):
        if name in {"adguardhome.yaml", "proxy.yaml"}:
            return {"heimdall"}
        if name in {"calibre.yaml", "kanidm.yaml", "linkwarden.yaml", "rsshub.yaml"}:
            return {"freyr"}
        if name == "mailserver.yaml":
            return {"athena"}
        if name == "restic.yaml":
            return {"athena", "freyr"}
        if name == "mullvad.yaml":
            return {"nidhogg", "sigurd"}
        if name == "tailscale.yaml":
            return {"eir", "tyr", "ymir", "sigurd", "nidhogg", "athena", "heimdall"}
        return set()

    def test_creation_rules_and_ciphertext_recipients(self):
        for path in sorted(SERVICES.iterdir()):
            if not path.is_file():
                continue
            with self.subTest(service=path.name):
                expected_age = {self.keys[h] for h in self.expected_hosts(path.name)}
                expected_pgp = [self.keys["johnson"]]
                for prefix in ("", "./"):
                    name = prefix + path.relative_to(ROOT).as_posix()
                    rule = next(r for r in self.rules if re.search(r["path_regex"], name))
                    groups = rule["key_groups"]
                    self.assertEqual(len(groups), 1)
                    self.assertFalse(set(groups[0]) - {"age", "pgp"})
                    self.assertCountEqual(groups[0].get("age", []), expected_age)
                    self.assertEqual(groups[0]["pgp"], expected_pgp)
                meta = yaml.safe_load(path.read_bytes())["sops"]
                self.assertFalse(
                    any(
                        meta.get(k)
                        for k in ("key_groups", "kms", "gcp_kms", "azure_kv", "hc_vault")
                    )
                )
                self.assertCountEqual([k["recipient"] for k in meta.get("age", [])], expected_age)
                self.assertEqual([k["fp"] for k in meta["pgp"]], expected_pgp)

    def test_user_credentials_use_yaml_and_match_recipient_policy(self):
        user = ROOT / "secrets/johnson"
        paths = [p for p in user.iterdir() if p.is_file()]
        paths += [p for p in (user / "credentials").iterdir() if p.is_file()]
        whole_files = {"github-copilot", "spotify-player", "wakatime"}
        for path in sorted(paths):
            with self.subTest(file=path.name):
                self.assertEqual(path.suffix, ".yaml")
                name = path.relative_to(ROOT).as_posix()
                rule = next(r for r in self.rules if re.search(r["path_regex"], name))
                [group] = rule["key_groups"]
                doc = yaml.safe_load(path.read_bytes())
                meta = doc["sops"]
                self.assertCountEqual(
                    [k["recipient"] for k in meta.get("age", [])], group.get("age", [])
                )
                self.assertEqual([k["fp"] for k in meta["pgp"]], group["pgp"])
                if path.stem in whole_files:
                    self.assertEqual(set(doc), {"data", "sops"})
                    self.assertTrue(doc["data"].startswith("ENC[AES256_GCM,"))

    def test_kanidm_does_not_escrow_builtin_account_passwords(self):
        fields = yaml.safe_load((SERVICES / "kanidm.yaml").read_bytes())
        self.assertNotIn("admin-password", fields.keys())
        self.assertNotIn("idm-admin-password", fields.keys())
        self.assertIn("oauth2-forgejo", fields.keys())

    def test_new_services_default_to_operator_recovery(self):
        rule = next(
            r for r in self.rules if re.search(r["path_regex"], "secrets/services/new.yaml")
        )
        self.assertEqual(rule["key_groups"], [{"pgp": [self.keys["johnson"]]}])

    def test_enrollment_and_admin_credentials_are_separate(self):
        for name, field in (
            ("tailscale", "tailscale_authKey"),
            ("tailscale-admin", "tailscale_apiToken"),
        ):
            doc = yaml.safe_load((SERVICES / f"{name}.yaml").read_bytes())
            self.assertEqual(set(doc), {field, "sops"})
            self.assertTrue(doc[field].startswith("ENC[AES256_GCM,"))
