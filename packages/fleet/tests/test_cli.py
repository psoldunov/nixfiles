import argparse
import contextlib
import datetime
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import support
import actions
import agent
import flow
import report
import test_flow
from report import Entry, Problem, Run
from inventory import UsageError
from runner import Step

import importlib.util

# fleet's entry point is __main__.py, which `import __main__` can't reach.
_spec = importlib.util.spec_from_file_location("fleet_main", Path(support.__file__).resolve().parent.parent / "fleet" / "__main__.py")
cli = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cli)


def problem_run(directory="/runs/20261109-140000-update"):
    return Run(
        action="update",
        hosts=("Whopper", "BigTasty", "BigMac"),
        local_host="Whopper",
        flake_dir="/home/p/.nixfiles",
        directory=directory,
        started="2026-11-09T14:00:00",
        revision="abc1234",
        entries=(
            Entry("Whopper", "update", warnings=("foo is deprecated",)),
            Entry(
                "BigTasty", "update", "failed", route="nixos-rebuild --target-host psoldunov@bigtasty", exit_code=1,
                log="/runs/x/BigTasty.update.log", errors=(Problem("attribute 'bar' missing", "error: attribute 'bar' missing"),),
                warnings=("foo is deprecated",),
            ),
            Entry("BigMac", "reboot", "failed", note="did not come back within 10 min"),
        ),
    )


class AskPlan(unittest.TestCase):
    def pick(self, choose):
        cfg = support.config("BigMac")
        with mock.patch.object(cli.inventory, "probe", return_value={h.name: False for h in cfg.hosts}), \
                mock.patch.object(cli.interactive, "pick_hosts", side_effect=lambda cfg, action, hosts, online: choose(hosts)), \
                mock.patch.object(cli.interactive, "confirm", return_value=False):
            return cli.ask_plan(cfg, "rebuild", support.console())

    def test_picking_every_host_in_the_menu_counts_as_all(self):
        self.assertTrue(self.pick(lambda hosts: hosts).from_all)
        self.assertFalse(self.pick(lambda hosts: hosts[:1]).from_all)


class Prompt(unittest.TestCase):
    def test_names_hosts_errors_warnings_and_the_report(self):
        text = agent.prompt(problem_run())
        self.assertIn("`fleet update` ran from Whopper", text)
        self.assertIn("- BigTasty: update failed, exit code 1, nixos-rebuild --target-host psoldunov@bigtasty.", text)
        self.assertIn("  attribute 'bar' missing", text)
        self.assertIn("  Log: /runs/x/BigTasty.update.log", text)
        self.assertIn("- BigMac: reboot failed.\n  did not come back within 10 min", text)
        self.assertIn("- Whopper, BigTasty: foo is deprecated", text)
        self.assertIn("/runs/20261109-140000-update/report.md", text)
        self.assertIn("which `fleet update <hosts>` to run", text)

    def test_installed_and_unknown(self):
        self.assertEqual(agent.installed(lambda name: "/bin/x" if name != "codex" else None), ["claude", "pi"])
        with self.assertRaises(ValueError):
            agent.hand_off("emacs", problem_run())

    def test_hand_off_execs_in_the_flake(self):
        with mock.patch.object(agent.os.path, "isdir", return_value=True), \
                mock.patch.object(agent.os, "chdir") as chdir, mock.patch.object(agent.os, "execvp") as execvp:
            agent.hand_off("pi", problem_run())
        chdir.assert_called_once_with("/home/p/.nixfiles")
        name, argv = execvp.call_args.args
        self.assertEqual((name, argv[0]), ("pi", "pi"))
        self.assertIn("attribute 'bar' missing", argv[1])


class Commands(unittest.TestCase):
    def setUp(self):
        self.cfg = support.config()

    def test_parser(self):
        args = cli.parser().parse_args(["clean", "bigtasty", "shackstack", "--reboot", "--wake"])
        self.assertEqual((args.command, args.hosts, args.reboot, args.wake), ("clean", ["bigtasty", "shackstack"], True, True))
        self.assertEqual(cli.parser().parse_args(["fix", "--agent", "codex"]).agent, "codex")

    def test_capable(self):
        hosts = list(self.cfg.hosts)
        self.assertEqual([h.name for h in cli.capable(self.cfg, "wake", hosts, True)], ["ShackStack"])
        self.assertEqual(len(cli.capable(self.cfg, "sleep", hosts, True)), 4)
        with self.assertRaisesRegex(UsageError, "can't sleep BigTasty"):
            cli.capable(self.cfg, "sleep", [self.cfg.host("BigTasty")], False)
        with self.assertRaisesRegex(UsageError, "can't wake Whopper"):
            cli.capable(self.cfg, "wake", [self.cfg.host("Whopper")], False)

    def test_no_hosts_without_a_terminal(self):
        args = argparse.Namespace(hosts=[], reboot=False, wake=False)
        with self.assertRaisesRegex(UsageError, "name the hosts to rebuild"):
            cli.run_action(self.cfg, "rebuild", args, support.console(), tty=False)

    def test_main_reports_usage_errors(self):
        raw = json.dumps(support.raw_config())
        err = io.StringIO()
        with contextlib.redirect_stderr(err):
            self.assertEqual(cli.main([raw, "sleep", "BigTasty"]), cli.EXIT_USAGE)
            self.assertEqual(cli.main([]), cli.EXIT_USAGE)
        self.assertIn("fleet: can't sleep BigTasty", err.getvalue())

    def test_report_and_fix_without_runs(self):
        with tempfile.TemporaryDirectory() as tmp:
            cfg = support.config(state=tmp)
            with self.assertRaisesRegex(UsageError, "no runs yet"):
                cli.show_report(cfg, None)
            directory = report.new_run_dir(cfg.state_dir, "clean", datetime.datetime(2026, 11, 9))
            report.write(Run("clean", ("Whopper",), "Whopper", "/f", str(directory), "2026-11-09T00:00:00", entries=(Entry("Whopper", "clean"),)))
            out = support.console()
            self.assertEqual(cli.fix(cfg, None, "claude", False, out), 0)
            self.assertIn("had no failures or evaluation warnings", out.text())

    def test_summary(self):
        with tempfile.TemporaryDirectory() as tmp:
            run = problem_run(tmp)
            result = cli.Result(run, report.write(run))
            out = support.console()
            cli.print_summary(result, out)
            text = out.text()
        self.assertIn("fleet update: 2 hosts failed", text)
        self.assertIn("FAILED   BigTasty", text)
        self.assertIn("attribute 'bar' missing; 1 evaluation warning", text)
        self.assertIn("Report: ", text)


class LocalPower(test_flow.FlowCase):
    """This machine reboots after the report is written, so the report says
    it is deferred, and is rewritten when it turns out not to happen."""

    def execute(self, script, tty=False, confirm=True, problems=False):
        hosts = ["Whopper", "BigTasty"] if problems else ["Whopper"]
        reboot = lambda cfg, host, tty: [Step(("sh", "-c", script))]
        execution = lambda cfg, plan, console: flow.Execution(cfg, plan, console, probe=lambda t: True)
        with mock.patch.object(cli, "Execution", execution), \
                mock.patch.dict(actions.BUILDERS, {"reboot": reboot}), \
                mock.patch.object(flow, "wait_for", lambda *a, **k: None), \
                mock.patch.object(cli.interactive, "confirm", return_value=confirm):
            code = cli.execute(self.cfg, self.plan("reboot", hosts), self.console, tty)
        return code, self.local_entry()

    def local_entry(self):
        run = report.load(report.find_run(self.cfg.state_dir, None))
        (entry,) = [e for e in run.entries if e.host == "Whopper"]
        return entry

    def test_a_reboot_that_runs_stays_deferred(self):
        code, entry = self.execute("true")
        self.assertEqual((code, entry.status), (0, "deferred"))
        self.assertIn("after writing this report", entry.note)

    def test_a_declined_reboot_is_recorded(self):
        code, entry = self.execute("echo never; exit 1", tty=True, confirm=False)
        self.assertEqual((code, entry.status), (0, "skipped"))
        self.assertIn("declined", entry.note)

    def test_a_failed_reboot_is_recorded(self):
        code, entry = self.execute("exit 5")
        self.assertEqual((code, entry.status, entry.exit_code), (cli.EXIT_FAILED, "failed", 5))

    def test_handing_off_to_an_agent_records_the_reboot_as_skipped(self):
        with mock.patch.object(cli.interactive, "pick_agent", return_value="claude"), \
                mock.patch.object(cli.agent, "installed", return_value=["claude"]), \
                mock.patch.object(cli.agent, "hand_off", side_effect=SystemExit):  # the real one execs
            with self.assertRaises(SystemExit):
                self.execute("exit 1", tty=True, problems=True)
        entry = self.local_entry()
        self.assertEqual(entry.status, "skipped")
        self.assertIn("claude", entry.note)


if __name__ == "__main__":
    unittest.main()
