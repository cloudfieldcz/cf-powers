import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[2] / 'bin' / 'mine-feedback'


def entry(kind, content, ts, **extra):
    return {'type': kind, 'timestamp': ts, 'message': {'content': content}, **extra}


class MineFeedbackTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = Path(tmp.name)
        self.claude = self.tmp / 'projects'
        self.repo = '/Users/x/src/projects/demo.app'
        sessions = self.claude / '-Users-x-src-projects-demo-app'
        sessions.mkdir(parents=True)
        rows = [
            entry('user', 'stary pozadavek', '2026-11-01T10:00:00Z'),
            entry('assistant', [{'type': 'text', 'text': 'Hotovo, mergnul jsem to.'}], '2026-12-02T10:00:00Z'),
            entry('user', 'nemerguj bez ptani', '2026-12-02T10:01:00Z'),
            entry('user', [{'type': 'tool_result', 'content': 'TOOL OUTPUT'}], '2026-12-02T10:02:00Z'),
            entry('user', '<task-notification>agent done</task-notification>', '2026-12-02T10:03:00Z'),
            entry('user', 'SUBAGENT PROMPT', '2026-12-02T10:04:00Z', isSidechain=True),
            entry('user', 'oprav to <system-reminder>NOISE</system-reminder>', '2026-12-02T10:05:00Z'),
        ]
        (sessions / 's1.jsonl').write_text('\n'.join(json.dumps(r) for r in rows))
        self.out = self.tmp / 'out'

    def run_tool(self, *args):
        return subprocess.run(
            [sys.executable, str(SCRIPT), self.repo, '--claude-dir', str(self.claude),
             '--out', str(self.out), *args],
            capture_output=True, text=True, check=True)

    def output(self):
        files = sorted(self.out.glob('demo.app-*.txt'))
        self.assertTrue(files)
        return files[-1].read_text()

    def test_keeps_user_corrections_with_agent_context(self):
        self.run_tool('--since', '2026-12-01')
        text = self.output()
        self.assertIn('nemerguj bez ptani', text)
        self.assertIn('mergnul jsem to', text)
        self.assertIn('oprav to', text)

    def test_drops_noise_and_old_messages(self):
        self.run_tool('--since', '2026-12-01')
        text = self.output()
        for noise in ('TOOL OUTPUT', 'agent done', 'SUBAGENT PROMPT', 'NOISE', 'stary pozadavek'):
            self.assertNotIn(noise, text)

    def test_reads_project_list_from_config_when_no_repo_given(self):
        config = self.tmp / 'projects.txt'
        config.write_text(f'# my projects\n{self.repo}\n\n')
        subprocess.run(
            [sys.executable, str(SCRIPT), '--config', str(config), '--claude-dir', str(self.claude),
             '--out', str(self.out), '--since', '2026-12-01'],
            capture_output=True, text=True, check=True)
        self.assertIn('nemerguj bez ptani', self.output())

    def test_missing_transcripts_warn_and_keep_state(self):
        result = subprocess.run(
            [sys.executable, str(SCRIPT), '/nowhere/else', '--claude-dir', str(self.claude),
             '--out', str(self.out)], capture_output=True, text=True, check=True)
        self.assertIn('no transcripts', result.stdout)
        state = self.out / 'last-run.json'
        self.assertNotIn('/nowhere/else', state.read_text() if state.exists() else '')

    def test_same_day_runs_do_not_overwrite(self):
        self.run_tool('--since', '2026-12-01')
        self.run_tool('--since', '2026-12-01')
        self.assertEqual(len(list(self.out.glob('demo.app-*.txt'))), 2)

    def test_second_run_without_since_continues_from_last_run(self):
        self.run_tool('--since', '2026-12-01')
        for f in self.out.glob('*.txt'):
            f.unlink()
        self.run_tool()
        self.assertEqual(list(self.out.glob('demo.app-*.txt')), [])


if __name__ == '__main__':
    unittest.main()
