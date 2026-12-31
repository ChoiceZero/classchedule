import unittest

from release import plan


class PlanTest(unittest.TestCase):
    def check(self, tags, channel, bump, version, previous, head=(), skip="false"):
        result = plan(tags, head, channel, bump)
        self.assertEqual((result["version"], result["previous"], result["skip"]), (version, previous, skip))

    def test_versions(self):
        self.check([], "stable", "patch", "1.0.0", "")
        self.check([], "beta", "patch", "1.0.0-beta.1", "")
        self.check(["1.0.0-beta.9", "1.0.0-beta.10"], "beta", "patch", "1.0.0-beta.11", "1.0.0-beta.10")
        self.check(["1.0.0-beta.1"], "stable", "patch", "1.0.0", "")
        self.check(["1.9.0", "1.10.0"], "stable", "patch", "1.10.1", "1.10.0")
        self.check(["1.0.0"], "stable", "minor", "1.1.0", "1.0.0")
        self.check(["1.0.0"], "stable", "major", "2.0.0", "1.0.0")
        # A pending 1.1.0 is not followed by a lower 1.0.1.
        self.check(["1.0.0", "1.1.0-beta.1"], "stable", "patch", "1.1.0", "1.0.0")

    def test_a_released_commit_is_skipped(self):
        self.check(["1.0.0"], "stable", "patch", "1.0.1", "1.0.0", head=["1.0.0"], skip="true")
        self.check(["1.0.0"], "stable", "minor", "1.1.0", "1.0.0", head=["1.0.0"])
        # A beta commit can still become the stable release.
        self.check(["1.0.0-beta.1"], "stable", "patch", "1.0.0", "", head=["1.0.0-beta.1"])


if __name__ == "__main__":
    unittest.main()
