#!/usr/bin/env python3
"""Unit tests for nura-oobe provisioning backend."""

import importlib.machinery
import importlib.util
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent


def load_apply_module():
    loader = importlib.machinery.SourceFileLoader("nura_oobe_apply", str(HERE / "nura-oobe-apply"))
    spec = importlib.util.spec_from_loader("nura_oobe_apply", loader)
    assert spec is not None
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


oobe_apply = load_apply_module()


class TestNuraOobeApply(unittest.TestCase):
    def test_validate_username(self):
        self.assertIsNone(oobe_apply.validate_username("nura"))
        self.assertIsNone(oobe_apply.validate_username("alex_01-dev"))
        self.assertIsNotNone(oobe_apply.validate_username(""))
        self.assertIsNotNone(oobe_apply.validate_username("Root"))
        self.assertIsNotNone(oobe_apply.validate_username("root"))
        self.assertIsNotNone(oobe_apply.validate_username("123user"))
        self.assertIsNotNone(oobe_apply.validate_username("bad name"))

    def test_apply_zh_cn_dry_run(self):
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            (root / "etc").mkdir(parents=True)
            (root / "usr/share/zoneinfo/Asia").mkdir(parents=True)
            (root / "usr/share/zoneinfo/Asia/Shanghai").write_bytes(b"TZif")
            (root / "etc/group").write_text("audio:x:1:\nvideo:x:2:\nwheel:x:3:\nkvm:x:4:\n", encoding="utf-8")

            rc = oobe_apply.apply_config(
                {
                    "language": "zh_CN",
                    "timezone": "Asia/Shanghai",
                    "username": "alice",
                    "password": "secretpassword",
                    "fde_passphrase": "",
                    "container_china_mirror": True,
                },
                root=root,
                dry_run=True,
            )
            self.assertEqual(rc, 0)
            self.assertEqual((root / "etc/default_user").read_text(encoding="utf-8"), "alice\n")
            locale_txt = (root / "etc/locale.conf").read_text(encoding="utf-8")
            self.assertIn("LANG=zh_CN.UTF-8", locale_txt)
            self.assertIn("LANGUAGE=zh_CN:zh", locale_txt)

            plasma_rc = (root / "home/alice/.config/plasma-localerc").read_text(encoding="utf-8")
            self.assertIn("LANG=zh_CN.UTF-8", plasma_rc)
            self.assertIn("LANGUAGE=zh_CN:zh", plasma_rc)

            mobile_rc = (root / "home/alice/.config/plasmamobilerc").read_text(encoding="utf-8")
            self.assertIn("[InitialStart]\nwizardRun=true\n", mobile_rc)

            keyboard_rc = (root / "home/alice/.config/plasmakeyboardrc").read_text(encoding="utf-8")
            self.assertIn("[General]\nenabledLocales=zh_CN,en_US\n", keyboard_rc)

            self.assertEqual(
                (root / "etc/nura-tricks/mirror-mode").read_text(encoding="utf-8"),
                "tuna\n",
            )
            self.assertEqual(
                (root / "home/alice/.config/nura-tricks/mirror-mode").read_text(encoding="utf-8"),
                "tuna\n",
            )
            self.assertIn("alice:100000:65536", (root / "etc/subuid").read_text(encoding="utf-8"))
            self.assertIn("alice:100000:65536", (root / "etc/subgid").read_text(encoding="utf-8"))
            self.assertTrue((root / "etc/localtime").is_symlink())

    def test_apply_en_us_official_mirror(self):
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            (root / "etc").mkdir(parents=True)
            rc = oobe_apply.apply_config(
                {
                    "language": "en_US",
                    "timezone": "UTC",
                    "username": "bob",
                    "password": "password123",
                    "fde_passphrase": "",
                    "container_china_mirror": False,
                },
                root=root,
                dry_run=True,
            )
            self.assertEqual(rc, 0)
            self.assertEqual((root / "etc/nura-tricks/mirror-mode").read_text(encoding="utf-8"), "official\n")
            self.assertIn("LANG=en_US.UTF-8", (root / "etc/locale.conf").read_text(encoding="utf-8"))
            self.assertIn(
                "[InitialStart]\nwizardRun=true\n",
                (root / "home/bob/.config/plasmamobilerc").read_text(encoding="utf-8"),
            )
            self.assertFalse((root / "home/bob/.config/plasmakeyboardrc").exists())

    def test_apply_zh_tw_sets_chinese_and_english_keyboard(self):
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            (root / "etc").mkdir(parents=True)
            rc = oobe_apply.apply_config(
                {
                    "language": "zh_TW",
                    "timezone": "Asia/Taipei",
                    "username": "carol",
                    "password": "password123",
                    "fde_passphrase": "",
                    "container_china_mirror": False,
                },
                root=root,
                dry_run=True,
            )
            self.assertEqual(rc, 0)
            keyboard_rc = (root / "home/carol/.config/plasmakeyboardrc").read_text(encoding="utf-8")
            self.assertIn("[General]\nenabledLocales=zh_TW,en_US\n", keyboard_rc)

    def test_preserves_existing_plasmakeyboardrc_keys(self):
        with tempfile.TemporaryDirectory() as td:
            home = Path(td)
            rc = home / ".config/plasmakeyboardrc"
            rc.parent.mkdir(parents=True)
            rc.write_text("[General]\nvibrationEnabled=true\nvibrationMs=30\n", encoding="utf-8")
            oobe_apply.write_plasma_keyboard_locales("zh_CN", home)
            txt = rc.read_text(encoding="utf-8")
            self.assertIn("vibrationEnabled=true\n", txt)
            self.assertIn("vibrationMs=30\n", txt)
            self.assertIn("enabledLocales=zh_CN,en_US\n", txt)

    def test_preserves_existing_plasmamobilerc_sections(self):
        with tempfile.TemporaryDirectory() as td:
            home = Path(td)
            rc = home / ".config/plasmamobilerc"
            rc.parent.mkdir(parents=True)
            rc.write_text("[General]\nnavigationPanelEnabled=false\n", encoding="utf-8")
            oobe_apply.write_plasma_initial_start_done(home)
            txt = rc.read_text(encoding="utf-8")
            self.assertIn("[General]\nnavigationPanelEnabled=false\n", txt)
            self.assertIn("[InitialStart]\nwizardRun=true\n", txt)

    def test_rejects_short_password(self):
        with tempfile.TemporaryDirectory() as td:
            rc = oobe_apply.apply_config(
                {
                    "language": "zh_CN",
                    "username": "alice",
                    "password": "123",
                },
                root=Path(td),
                dry_run=True,
            )
            self.assertEqual(rc, 2)


if __name__ == "__main__":
    unittest.main(verbosity=2)
