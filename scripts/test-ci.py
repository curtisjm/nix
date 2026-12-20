import unittest

from ci import builds, plan, select


class Scope(unittest.TestCase):
    def test_docs(self):
        self.assertEqual(select({"README.md", "docs/neovim.md"}), ("check-scan", set()))

    def test_editor(self):
        recipe, targets = select({"docs/neovim.md", "modules/features/neovim/keymaps.nix"})
        self.assertEqual(recipe, "check-fast")
        for system in ("x86_64-linux", "aarch64-darwin"):
            self.assertEqual(
                list(builds(targets, system)),
                [
                    f".#checks.{system}.neovim",
                    f".#checks.{system}.neovim-workflow",
                ],
            )

    def test_editor_appearance(self):
        for ext in ("lua", "nix"):
            _, targets = select({f"modules/features/neovim/appearance.{ext}"})
            self.assertEqual(targets, {"neovim", "neovim-workflow", "theme-catalog"})

    def test_enrollment(self):
        paths = {".sops.yaml", "secrets/hosts/thinkpad.yaml"}
        before = (
            b"keys:\n  thinkpad: &thinkpad UNENROLLED-thinkpad\n  recovery: &recovery age1pq1old\n"
        )
        after = before.replace(b"UNENROLLED-thinkpad", b"age1pq1new")
        self.assertEqual(select(paths, before, after), ("check-fast", {"thinkpad", "secrets-edit"}))
        for policy in (after + b"creation_rules: []\n", after.replace(b"old", b"new"), b""):
            self.assertEqual(select(paths, before, policy), plan(None))
        self.assertEqual(select({".sops.yaml"}, before, after), plan(None))

    def test_mixed(self):
        _, targets = select(
            {"modules/hosts/home-server/default.nix", "modules/features/neovim/options.nix"}
        )
        self.assertEqual(targets, {"home-server", "mcp-policy", "neovim", "neovim-workflow"})
        _, targets = select({"modules/features/desktop/capture.nix"})
        self.assertIn("desktop", targets)
        self.assertIn("thinkpad", targets)
        self.assertEqual(list(builds(targets, "aarch64-darwin")), [])

    def test_native_checks(self):
        _, targets = select({"modules/checks/storage.nix"})
        self.assertEqual(list(builds(targets, "x86_64-linux")), [".#checks.x86_64-linux.storage"])
        self.assertEqual(list(builds(targets, "aarch64-darwin")), [])

    def test_full(self):
        recipe, targets = plan(None)
        self.assertEqual(recipe, "check-ci")
        self.assertTrue(
            {
                "mbp",
                "thinkpad",
                "home-server",
                "office-server",
                "deploy-vm",
                "neovim",
                "account",
                "ssh",
                "agent-helpers",
                "storage",
            }
            <= targets
        )
        for paths in (
            set(),
            {"flake.lock"},
            {"flake.nix"},
            {"modules/roles/base.nix"},
            {"modules/security/ssh.nix"},
            {"modules/security/containers.nix"},
            {"docs/new.nix"},
            {"modules/hosts/new/default.nix"},
            {"README.md", "unknown"},
        ):
            self.assertEqual(select(paths), (recipe, targets), paths)


if __name__ == "__main__":
    unittest.main()
