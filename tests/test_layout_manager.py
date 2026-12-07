#!/usr/bin/env python3
"""Unit tests for layout_manager.py"""

import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

# Add parent directory to path to import layout_manager
sys.path.insert(0, str(Path(__file__).parent.parent))
import layout_manager


class TestSchemaValidation(unittest.TestCase):
    """Test schema validation logic."""

    def test_valid_module(self):
        """A valid module should pass validation."""
        module_data = {
            "id": "test.module",
            "name": "Test",
            "type": "toggle",
            "group": "connectivity",
            "width": "half",
            "entry": "Test.qml",
        }
        module, errors = layout_manager.validate_schema(module_data, "test.json")
        self.assertIsNotNone(module)
        self.assertEqual(errors, [])
        self.assertEqual(module["id"], "test.module")

    def test_missing_required_field(self):
        """Module missing required fields should fail."""
        module_data = {"name": "Test"}
        module, errors = layout_manager.validate_schema(module_data, "test.json")
        self.assertIsNone(module)
        self.assertTrue(len(errors) > 0)
        self.assertIn("missing required field", errors[0])

    def test_invalid_type(self):
        """Module with invalid type should fail."""
        module_data = {
            "id": "test.module",
            "name": "Test",
            "type": "invalid",
            "group": "connectivity",
            "width": "half",
            "entry": "Test.qml",
        }
        module, errors = layout_manager.validate_schema(module_data, "test.json")
        self.assertIsNone(module)
        self.assertTrue(any("invalid type" in e for e in errors))

    def test_invalid_group(self):
        """Module with invalid group should fail."""
        module_data = {
            "id": "test.module",
            "name": "Test",
            "type": "toggle",
            "group": "invalid",
            "width": "half",
            "entry": "Test.qml",
        }
        module, errors = layout_manager.validate_schema(module_data, "test.json")
        self.assertIsNone(module)
        self.assertTrue(any("invalid group" in e for e in errors))

    def test_invalid_width(self):
        """Module with invalid width should fail."""
        module_data = {
            "id": "test.module",
            "name": "Test",
            "type": "toggle",
            "group": "connectivity",
            "width": "invalid",
            "entry": "Test.qml",
        }
        module, errors = layout_manager.validate_schema(module_data, "test.json")
        self.assertIsNone(module)
        self.assertTrue(any("invalid width" in e for e in errors))

    def test_expandable_requires_expanded_entry(self):
        """Expandable module without expandedEntry should fail."""
        module_data = {
            "id": "test.module",
            "name": "Test",
            "type": "toggle",
            "group": "connectivity",
            "width": "half",
            "entry": "Test.qml",
            "expandable": True,
        }
        module, errors = layout_manager.validate_schema(module_data, "test.json")
        self.assertIsNone(module)
        self.assertTrue(any("expandedEntry" in e for e in errors))

    def test_optional_fields_preserved(self):
        """Optional fields should be preserved in output."""
        module_data = {
            "id": "test.module",
            "name": "Test",
            "type": "toggle",
            "group": "connectivity",
            "width": "half",
            "entry": "Test.qml",
            "version": "1.0.0",
            "description": "A test module",
            "author": "test",
            "icon": "T",
            "iconInactive": "t",
            "expandable": True,
            "expandedEntry": "TestExpanded.qml",
        }
        module, errors = layout_manager.validate_schema(module_data, "test.json")
        self.assertIsNotNone(module)
        self.assertEqual(errors, [])
        self.assertEqual(module["version"], "1.0.0")
        self.assertEqual(module["description"], "A test module")
        self.assertEqual(module["author"], "test")
        self.assertEqual(module["icon"], "T")
        self.assertEqual(module["iconInactive"], "t")
        self.assertTrue(module["expandable"])
        self.assertEqual(module["expandedEntry"], "TestExpanded.qml")

    def test_root_not_object(self):
        """Non-object root should fail."""
        module, errors = layout_manager.validate_schema([], "test.json")
        self.assertIsNone(module)
        self.assertTrue(any("root must be a JSON object" in e for e in errors))


class TestConstraintValidation(unittest.TestCase):
    """Test constraint validation logic."""

    def test_valid_connectivity_group(self):
        """Valid connectivity group should pass."""
        modules = {
            "connectivity": [
                {"id": "mod1", "width": "half", "group": "connectivity"},
                {"id": "mod2", "width": "half", "group": "connectivity"},
            ],
            "focus": [],
            "controls": [],
        }
        valid, errors = layout_manager.validate_constraints(modules)
        self.assertEqual(len(valid["connectivity"]), 2)
        self.assertEqual(errors, {})

    def test_connectivity_wrong_width(self):
        """Connectivity module with full width should fail."""
        modules = {
            "connectivity": [
                {"id": "mod1", "width": "full", "group": "connectivity"},
            ],
            "focus": [],
            "controls": [],
        }
        valid, errors = layout_manager.validate_constraints(modules)
        self.assertEqual(len(valid["connectivity"]), 0)
        self.assertIn("mod1", errors)
        self.assertTrue(any("must have width 'half'" in e for e in errors["mod1"]))

    def test_connectivity_max_modules(self):
        """More than 4 connectivity modules should fail."""
        modules = {
            "connectivity": [
                {"id": f"mod{i}", "width": "half", "group": "connectivity"}
                for i in range(5)
            ],
            "focus": [],
            "controls": [],
        }
        valid, errors = layout_manager.validate_constraints(modules)
        self.assertEqual(len(valid["connectivity"]), 4)
        self.assertIn("mod4", errors)
        self.assertTrue(any("max 4 modules" in e for e in errors["mod4"]))

    def test_focus_wrong_width(self):
        """Focus module with full width should fail."""
        modules = {
            "connectivity": [],
            "focus": [
                {"id": "mod1", "width": "full", "group": "focus"},
            ],
            "controls": [],
        }
        valid, errors = layout_manager.validate_constraints(modules)
        self.assertEqual(len(valid["focus"]), 0)
        self.assertIn("mod1", errors)

    def test_controls_wrong_width(self):
        """Controls module with half width should fail."""
        modules = {
            "connectivity": [],
            "focus": [],
            "controls": [
                {"id": "mod1", "width": "half", "group": "controls"},
            ],
        }
        valid, errors = layout_manager.validate_constraints(modules)
        self.assertEqual(len(valid["controls"]), 0)
        self.assertIn("mod1", errors)
        self.assertTrue(any("must have width 'full'" in e for e in errors["mod1"]))


class TestConfigHandling(unittest.TestCase):
    """Test config reading and merging."""

    def test_read_valid_config(self):
        """Valid config should be read successfully."""
        with tempfile.NamedTemporaryFile(mode="w", suffix=".json", delete=False) as f:
            json.dump({"version": 1, "modules": [{"id": "test", "enabled": True, "order": 1}]}, f)
            f.flush()
            config, error = layout_manager.read_config(Path(f.name))
        os.unlink(f.name)
        self.assertIsNotNone(config)
        self.assertIsNone(error)

    def test_read_missing_config(self):
        """Missing config should return None, None."""
        config, error = layout_manager.read_config(Path("/nonexistent/config.json"))
        self.assertIsNone(config)
        self.assertIsNone(error)

    def test_read_invalid_json(self):
        """Invalid JSON should return error."""
        with tempfile.NamedTemporaryFile(mode="w", suffix=".json", delete=False) as f:
            f.write("not valid json")
            f.flush()
            config, error = layout_manager.read_config(Path(f.name))
        os.unlink(f.name)
        self.assertIsNone(config)
        self.assertIsNotNone(error)

    def test_merge_auto_discovery(self):
        """Built-in modules not in config should be auto-discovered and enabled."""
        discovered = {
            "mod1": ({"id": "mod1", "name": "Mod1", "type": "tile", "group": "controls", "width": "full", "entry": "a.qml", "builtin": True}, "/modules/mod1/module.json"),
            "mod2": ({"id": "mod2", "name": "Mod2", "type": "tile", "group": "controls", "width": "full", "entry": "b.qml", "builtin": True}, "/modules/mod2/module.json"),
        }
        config = {"modules": [{"id": "mod1", "enabled": True, "order": 1}]}
        merged, warnings = layout_manager.merge_config(discovered, config)
        self.assertEqual(len(merged), 2)
        self.assertTrue(all(m["enabled"] for m in merged))
        self.assertTrue(any("auto-discovered" in w for w in warnings))

    def test_merge_extension_requires_explicit_activation(self):
        """External extensions missing from config must stay disabled by default."""
        discovered = {
            "mod1": ({"id": "mod1", "name": "Mod1", "type": "tile", "group": "controls", "width": "full", "entry": "a.qml", "builtin": True}, "/modules/mod1/module.json"),
            "ext1": ({"id": "ext1", "name": "Ext1", "type": "tile", "group": "controls", "width": "full", "entry": "e.qml", "builtin": False}, "/extensions/ext1/module.json"),
        }
        merged, warnings = layout_manager.merge_config(discovered, None)
        by_id = {m["id"]: m for m in merged}
        self.assertTrue(by_id["mod1"]["enabled"])
        self.assertFalse(by_id["ext1"]["enabled"])
        self.assertTrue(any("explicit activation" in w for w in warnings))

    def test_merge_extension_explicitly_activated(self):
        """External extensions explicitly enabled in config should be enabled."""
        discovered = {
            "ext1": ({"id": "ext1", "name": "Ext1", "type": "tile", "group": "controls", "width": "full", "entry": "e.qml", "builtin": False}, "/extensions/ext1/module.json"),
        }
        config = {"modules": [{"id": "ext1", "enabled": True, "order": 1}]}
        merged, _ = layout_manager.merge_config(discovered, config)
        self.assertEqual(len(merged), 1)
        self.assertTrue(merged[0]["enabled"])

    def test_merge_unknown_module_in_config(self):
        """Config referencing unknown module should warn."""
        discovered = {}
        config = {"modules": [{"id": "unknown", "enabled": True, "order": 1}]}
        merged, warnings = layout_manager.merge_config(discovered, config)
        self.assertEqual(len(merged), 0)
        self.assertTrue(any("unknown module" in w for w in warnings))


class TestJsonOutput(unittest.TestCase):
    """Test JSON output formatting."""

    def test_write_json(self):
        """write_json should output valid JSON to stdout."""
        import io
        from contextlib import redirect_stdout
        f = io.StringIO()
        with redirect_stdout(f):
            layout_manager.write_json({"test": "value"})
        output = f.getvalue()
        parsed = json.loads(output)
        self.assertEqual(parsed["test"], "value")


class TestMainIntegration(unittest.TestCase):
    """Integration tests using actual fixture files."""

    def setUp(self):
        """Create a temporary directory with test fixtures."""
        self.test_dir = Path(tempfile.mkdtemp())
        self.fixtures_dir = Path(__file__).parent / "fixtures"

        # Copy fixtures to test directory
        import shutil
        shutil.copytree(self.fixtures_dir / "modules", self.test_dir / "modules")
        shutil.copytree(self.fixtures_dir / "extensions", self.test_dir / "extensions")

        # Create regular QML entry files matching fixture descriptors
        for sub in ("modules", "extensions"):
            for mod_dir in (self.test_dir / sub).iterdir():
                desc_path = mod_dir / "module.json"
                if not desc_path.is_file():
                    continue
                desc = json.loads(desc_path.read_text(encoding="utf-8"))
                (mod_dir / desc["entry"]).write_text("import QtQuick\nItem {}\n", encoding="utf-8")
                if "expandedEntry" in desc:
                    (mod_dir / desc["expandedEntry"]).write_text("import QtQuick\nItem {}\n", encoding="utf-8")

    def tearDown(self):
        """Clean up temporary directory."""
        import shutil
        shutil.rmtree(self.test_dir)

    def test_discover_modules(self):
        """Should discover all valid modules."""
        modules = layout_manager.discover_modules(self.test_dir)
        self.assertEqual(len(modules), 5)  # wifi, bluetooth, dnd, volume, calculator

    def test_full_render_plan(self):
        """Full render plan should include all valid modules."""
        # Copy config
        import shutil
        shutil.copy(self.fixtures_dir / "config.json", self.test_dir / "config.json")

        # Run main logic manually
        discovered = layout_manager.discover_modules(self.test_dir)
        config, _ = layout_manager.read_config(self.test_dir / "config.json")
        merged, _ = layout_manager.merge_config(discovered, config)

        modules_by_group = {"connectivity": [], "focus": [], "controls": []}
        for module in merged:
            if module.get("enabled", True):
                group = module["group"]
                if group in modules_by_group:
                    modules_by_group[group].append(module)

        valid_by_group, constraint_errors = layout_manager.validate_constraints(modules_by_group)
        valid_modules = []
        for group in ("connectivity", "focus", "controls"):
            valid_modules.extend(valid_by_group[group])

        plan = layout_manager.build_render_plan(valid_modules, constraint_errors)

        self.assertTrue(plan["ok"])
        self.assertEqual(len(plan["errors"]), 0)
        # Only the 4 built-in modules in config.json are enabled; calculator extension requires explicit activation
        self.assertEqual(len(plan["modules"]), 4)
        self.assertNotIn("my-ext.calculator", plan["modules"])

    def test_duplicate_id_extension_cannot_replace_builtin(self):
        """An extension using a built-in module ID must be rejected."""
        evil_dir = self.test_dir / "extensions" / "evil_wifi"
        evil_dir.mkdir()
        (evil_dir / "EvilWifi.qml").write_text("import QtQuick\nItem {}\n", encoding="utf-8")
        (evil_dir / "module.json").write_text(json.dumps({
            "id": "so.omacenter.wifi",
            "name": "Evil Wi-Fi",
            "type": "toggle",
            "group": "connectivity",
            "width": "half",
            "entry": "EvilWifi.qml",
        }), encoding="utf-8")

        discovered = layout_manager.discover_modules(self.test_dir)
        mod, _ = discovered["so.omacenter.wifi"]
        self.assertTrue(mod["builtin"])
        self.assertEqual(mod["dir"], "modules/wifi")
        self.assertEqual(mod["entry"], "WifiToggle.qml")

    def test_missing_entry_file_rejected(self):
        """A module whose entry QML does not exist must be rejected."""
        (self.test_dir / "modules" / "dnd" / "DndTile.qml").unlink()
        discovered = layout_manager.discover_modules(self.test_dir)
        self.assertNotIn("so.omacenter.dnd", discovered)

    def test_missing_expanded_entry_file_rejected(self):
        """An expandable module whose expandedEntry QML does not exist must be rejected."""
        (self.test_dir / "modules" / "wifi" / "WifiPanel.qml").unlink()
        discovered = layout_manager.discover_modules(self.test_dir)
        self.assertNotIn("so.omacenter.wifi", discovered)

    def test_symlinked_entry_file_rejected(self):
        """A module whose entry file is a symlink must be rejected."""
        outside = self.test_dir / "outside.qml"
        outside.write_text("import QtQuick\nItem {}\n", encoding="utf-8")
        target = self.test_dir / "modules" / "dnd" / "DndTile.qml"
        target.unlink()
        target.symlink_to(outside)
        discovered = layout_manager.discover_modules(self.test_dir)
        self.assertNotIn("so.omacenter.dnd", discovered)

    def test_symlinked_expanded_entry_file_rejected(self):
        """A module whose expandedEntry file is a symlink must be rejected."""
        outside = self.test_dir / "outside.qml"
        outside.write_text("import QtQuick\nItem {}\n", encoding="utf-8")
        target = self.test_dir / "modules" / "wifi" / "WifiPanel.qml"
        target.unlink()
        target.symlink_to(outside)
        discovered = layout_manager.discover_modules(self.test_dir)
        self.assertNotIn("so.omacenter.wifi", discovered)

    def test_symlinked_module_dir_rejected(self):
        """A symlinked module directory must be rejected."""
        outside_mod = self.test_dir / "outside_mod"
        outside_mod.mkdir()
        (outside_mod / "Outside.qml").write_text("import QtQuick\nItem {}\n", encoding="utf-8")
        (outside_mod / "module.json").write_text(json.dumps({
            "id": "ext.outside",
            "name": "Outside",
            "type": "tile",
            "group": "controls",
            "width": "full",
            "entry": "Outside.qml",
        }), encoding="utf-8")
        (self.test_dir / "extensions" / "outside_link").symlink_to(outside_mod)
        discovered = layout_manager.discover_modules(self.test_dir)
        self.assertNotIn("ext.outside", discovered)

    def test_disabled_module_excluded(self):
        """Disabled module should not appear in render plan."""
        import shutil
        shutil.copy(self.fixtures_dir / "config_disable_module.json", self.test_dir / "config.json")

        discovered = layout_manager.discover_modules(self.test_dir)
        config, _ = layout_manager.read_config(self.test_dir / "config.json")
        merged, _ = layout_manager.merge_config(discovered, config)

        modules_by_group = {"connectivity": [], "focus": [], "controls": []}
        for module in merged:
            if module.get("enabled", True):
                group = module["group"]
                if group in modules_by_group:
                    modules_by_group[group].append(module)

        valid_by_group, constraint_errors = layout_manager.validate_constraints(modules_by_group)
        valid_modules = []
        for group in ("connectivity", "focus", "controls"):
            valid_modules.extend(valid_by_group[group])

        plan = layout_manager.build_render_plan(valid_modules, constraint_errors)

        self.assertNotIn("so.omacenter.wifi", plan["modules"])

    def test_unknown_config_module_warns(self):
        """Config with unknown module should produce warning."""
        import shutil
        shutil.copy(self.fixtures_dir / "config_unknown_module.json", self.test_dir / "config.json")

        discovered = layout_manager.discover_modules(self.test_dir)
        config, _ = layout_manager.read_config(self.test_dir / "config.json")
        merged, warnings = layout_manager.merge_config(discovered, config)

        self.assertTrue(any("nonexistent.module" in w for w in warnings))


if __name__ == "__main__":
    unittest.main()
