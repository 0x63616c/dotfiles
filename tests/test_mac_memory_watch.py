"""Tests for mac-memory-watch (home/dot_local/bin/executable_mac-memory-watch): parsers and decisions, fake readings."""

import importlib.machinery
import importlib.util
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SOURCE = Path(__file__).resolve().parents[1] / "home/dot_local/bin/executable_mac-memory-watch"
loader = importlib.machinery.SourceFileLoader("mac_memory_watch", str(SOURCE))
spec = importlib.util.spec_from_loader(loader.name, loader)
watch = importlib.util.module_from_spec(spec)
loader.exec_module(watch)

GB = watch.GB
LIMITS = watch.THRESHOLDS
NOW = 1_800_000_000.0


def readings(**over):
    base = {
        "pressure": 1,
        "swap_bytes": 2 * GB,
        "fseventsd": {"pid": 56318, "bytes": 10 * 1024**2},
        "simulators": [{"name": "vov-slot-1", "udid": "U1", "bytes": 8 * GB}],
        "top": [
            {"pid": 1, "name": "VirtualMachine", "bytes": 10 * GB},
            {"pid": 2, "name": "rust-analyzer", "bytes": 2 * GB},
        ],
    }
    base.update(over)
    return base


def sims(n):
    return [{"name": f"sim-{i}", "udid": f"U{i}", "bytes": 8 * GB} for i in range(n)]


class ParseTests(unittest.TestCase):
    def test_sizes(self):
        self.assertEqual(watch.size("4640K"), 4640 * 1024)
        self.assertEqual(watch.size("2008M+"), 2008 * 1024**2)
        self.assertEqual(watch.size("10G"), 10 * GB)
        self.assertEqual(watch.size("14095.50M"), int(14095.5 * 1024**2))
        with self.assertRaises(ValueError):
            watch.size("lots")

    def test_swap(self):
        text = "vm.swapusage: total = 15360.00M  used = 14095.31M  free = 1264.69M  (encrypted)"
        self.assertEqual(watch.parse_swap(text), int(14095.31 * 1024**2))

    def test_top_skips_the_header(self):
        text = "Processes: 1082 total\nPhysMem: 58G used\n\nPID    MEM\n616    2008M\n56318  4640K+\n"
        self.assertEqual(watch.parse_top(text), {616: 2008 * 1024**2, 56318: 4640 * 1024})

    def test_ps_keeps_spaces_in_paths(self):
        procs = watch.parse_ps(
            "  1     0 /sbin/launchd\n89506     1 /System/Applications/Siri AI.app/Contents/MacOS/Siri AI\n"
        )
        self.assertEqual(procs[89506], (1, "/System/Applications/Siri AI.app/Contents/MacOS/Siri AI"))

    def test_booted_simulators(self):
        text = json.dumps(
            {
                "devices": {
                    "iOS-27-2": [
                        {"name": "a", "udid": "U1", "state": "Booted"},
                        {"name": "b", "udid": "U2", "state": "Shutdown"},
                    ],
                    "tvOS": [],
                }
            }
        )
        self.assertEqual(watch.parse_simulators(text), [("a", "U1")])

    def test_simulator_memory_is_its_launchd_sim_tree(self):
        procs = {10: (1, "launchd_sim"), 11: (10, "a"), 12: (11, "b"), 20: (1, "launchd_sim"), 21: (20, "c")}
        commands = {
            10: "launchd_sim /Users/x/Library/Developer/CoreSimulator/Devices/U1/data/var/run/launchd_bootstrap.plist",
            20: "launchd_sim /Users/x/Library/Developer/CoreSimulator/Devices/U2/data/var/run/launchd_bootstrap.plist",
        }
        footprints = {10: 1, 11: 2, 12: 4, 20: 8, 21: 16}
        self.assertEqual(watch.simulator_bytes("U1", footprints, procs, commands), 7)
        self.assertEqual(watch.simulator_bytes("U9", footprints, procs, commands), 0)

    def test_biggest(self):
        top = watch.biggest({1: 5, 2: 50, 3: 20}, {2: (1, "/usr/bin/big"), 3: (1, "/x/mid")}, n=2)
        self.assertEqual([(p["name"], p["bytes"]) for p in top], [("big", 50), ("mid", 20)])


class CausesTests(unittest.TestCase):
    def keyed(self, r, limits=LIMITS):
        return {c["key"]: c for c in watch.causes(r, limits)}

    def test_normal_has_no_causes(self):
        self.assertEqual(watch.causes(readings(), LIMITS), [])
        self.assertEqual(watch.level([]), "normal")

    def test_pressure_levels(self):
        self.assertEqual(self.keyed(readings(pressure=2))["pressure"]["severity"], "warning")
        found = watch.causes(readings(pressure=4), LIMITS)
        self.assertEqual((found[0]["severity"], watch.level(found)), ("critical", "critical"))
        self.assertIn("VirtualMachine 10 GB", found[0]["message"])

    def test_swap(self):
        self.assertNotIn("swap", self.keyed(readings(swap_bytes=16 * GB)))
        self.assertEqual(self.keyed(readings(swap_bytes=17 * GB))["swap"]["severity"], "warning")
        self.assertEqual(self.keyed(readings(swap_bytes=60 * GB))["swap"]["severity"], "critical")

    def test_fseventsd_names_the_kill(self):
        c = self.keyed(readings(fseventsd={"pid": 56318, "bytes": 12 * GB}))["fseventsd"]
        self.assertEqual(c["message"], "fseventsd is 12 GB; run: sudo kill 56318")
        self.assertEqual(c["severity"], "warning")
        self.assertNotIn("fseventsd", self.keyed(readings(fseventsd={"pid": 1, "bytes": 2 * GB})))

    def test_simulators(self):
        self.assertNotIn("simulators", self.keyed(readings(simulators=sims(3))))
        c = self.keyed(readings(simulators=sims(5)))["simulators"]
        self.assertTrue(c["message"].startswith("5 Simulators booted (40 GB): sim-0, sim-1, sim-2, sim-3, sim-4"))
        self.assertEqual(self.keyed(readings(simulators=sims(7)))["simulators"]["severity"], "critical")

    def test_missing_readings_are_no_cause(self):
        r = readings(pressure=None, swap_bytes=None, fseventsd=None, simulators=None, top=[])
        self.assertEqual(watch.causes(r, LIMITS), [])

    def test_threshold_override_from_env(self):
        limits = watch.thresholds({"MAC_MEMORY_WATCH_SWAP_GB": "0,0"})
        self.assertEqual(limits["swap_gb"], (0.0, 0.0))
        self.assertEqual(limits["simulators"], LIMITS["simulators"])
        self.assertEqual(self.keyed(readings(), limits)["swap"]["severity"], "critical")


class DueTests(unittest.TestCase):
    swap = {"key": "swap", "severity": "warning", "value": 20.0, "message": "m"}

    def test_first_time_then_cooldown_then_again(self):
        out, record = watch.due([self.swap], {}, NOW)
        self.assertEqual(out, [self.swap])
        self.assertEqual(watch.due([self.swap], record, NOW + 3599)[0], [])
        self.assertEqual(watch.due([self.swap], record, NOW + 3600)[0], [self.swap])

    def test_worse_breaks_the_cooldown(self):
        _, record = watch.due([self.swap], {}, NOW)
        self.assertEqual(watch.due([dict(self.swap, value=24.0)], record, NOW + 60)[0], [])
        self.assertEqual(len(watch.due([dict(self.swap, value=25.0)], record, NOW + 60)[0]), 1)
        self.assertEqual(len(watch.due([dict(self.swap, severity="critical")], record, NOW + 60)[0]), 1)

    def test_cleared_cause_stays_quiet_until_the_hour_is_up(self):
        _, record = watch.due([self.swap], {}, NOW)
        _, record = watch.due([], record, NOW + 300)
        self.assertEqual(watch.due([self.swap], record, NOW + 600)[0], [])
        _, record = watch.due([], record, NOW + 3600)
        self.assertEqual(record, {})


class HintTests(unittest.TestCase):
    state = {"epoch": NOW, "level": "warning", "causes": [{"message": "fseventsd is 12 GB; run: sudo kill 1"}]}

    def test_fresh_warning(self):
        text = watch.hint(self.state, NOW + 120)
        self.assertIn("short of memory (warning, checked 2 min ago", text)
        self.assertIn("- fseventsd is 12 GB; run: sudo kill 1", text)
        self.assertIn("just check", text)

    def test_silent_when_normal_stale_or_missing(self):
        self.assertEqual(watch.hint(dict(self.state, level="normal"), NOW), "")
        self.assertEqual(watch.hint(self.state, NOW + 15 * 60), "")
        self.assertEqual(watch.hint({}, NOW), "")


class CheckTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.dir = Path(self.tmp.name) / "state"
        self.sent = []

    def run_once(self, r, now, errors=()):
        return watch.check(lambda: (r, list(errors)), self.sent.append, self.dir, now, LIMITS)

    def test_writes_state_and_log_and_notifies_once(self):
        r = readings(pressure=4, fseventsd={"pid": 7, "bytes": 66 * GB})
        state = self.run_once(r, NOW)
        self.assertEqual([c["key"] for c in self.sent], ["pressure", "fseventsd"])
        saved = json.loads((self.dir / "state.json").read_text())
        self.assertEqual((saved["level"], saved["notified_now"]), ("critical", ["pressure", "fseventsd"]))
        self.assertEqual(saved["readings"], state["readings"])
        self.run_once(r, NOW + 300, errors=["simulators: boom"])
        self.assertEqual(len(self.sent), 2)
        log = (self.dir / "log").read_text().splitlines()
        self.assertEqual(len(log), 2)
        self.assertIn("level=critical", log[1])
        self.assertIn("error=simulators: boom", log[1])
        self.assertIn("sudo kill 7", log[1])

    def test_normal_run(self):
        self.assertEqual(self.run_once(readings(), NOW)["level"], "normal")
        self.assertEqual(self.sent, [])

    def test_hint_command_reads_the_state_dir(self):
        env = {"MAC_MEMORY_WATCH_STATE": str(self.dir), "PATH": "/usr/bin:/bin"}
        cmd = [sys.executable, str(SOURCE), "hint"]
        self.assertEqual(subprocess.run(cmd, env=env, capture_output=True, text=True, check=True).stdout, "")
        self.dir.mkdir()
        (self.dir / "state.json").write_text("not json")
        self.assertEqual(subprocess.run(cmd, env=env, capture_output=True, text=True, check=True).stdout, "")


if __name__ == "__main__":
    unittest.main()
