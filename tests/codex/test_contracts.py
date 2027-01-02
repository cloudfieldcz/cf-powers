#!/usr/bin/env python3
"""Offline manifest/resource contracts and observable integrity-checker behavior."""
import hashlib
import json
import os
import re
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]

class PluginContracts(unittest.TestCase):
    def test_manifest_resolves_shared_tree(self):
        marketplace = json.loads((ROOT / '.agents/plugins/marketplace.json').read_text())
        entries = [p for p in marketplace['plugins'] if p['name'] == 'cf-powers']
        self.assertEqual(len(entries), 1)
        source = entries[0]['source']
        self.assertEqual(source['source'], 'local')
        plugin = (ROOT / source['path']).resolve()
        self.assertEqual(plugin, ROOT)
        codex = json.loads((plugin / '.codex-plugin/plugin.json').read_text())
        claude = json.loads((plugin / '.claude-plugin/plugin.json').read_text())
        claude_market = json.loads((plugin / '.claude-plugin/marketplace.json').read_text())
        self.assertEqual(codex['name'], entries[0]['name'])
        self.assertEqual(codex['version'], claude['version'])
        self.assertEqual(codex['version'], claude_market['plugins'][0]['version'])
        # Empty object suppresses default hook discovery; absence/list/null do not.
        self.assertEqual(codex['hooks'], {})
        self.assertTrue((plugin / 'hooks/hooks.json').is_file())
        self.assertEqual((plugin / codex['skills']).resolve(), ROOT / 'skills')
        for role in ['code', 'business-analyst', 'developer', 'security', 'performance']:
            self.assertTrue((plugin / f'agents/{role}-reviewer.md').is_file())
        for ref in ['runtime', 'claude-code-tools', 'codex-tools', 'technical-english', 'events']:
            self.assertTrue((plugin / f'skills/using-superpowers/references/{ref}.md').is_file())

class EventContract(unittest.TestCase):
    TYPE = re.compile(r'`((?:run|unit|agent|step|review|fix|train|deploy|question|answer|command)\.[a-z_]+)`')

    def test_schemas_parse(self):
        names = {p.stem for p in (ROOT / 'docs/fabriika-contract/schemas').glob('*.json')
                 if json.loads(p.read_text())['$id'].startswith('urn:fabriika:contract:v1:')}
        self.assertEqual(names, {f'{n}.schema' for n in ['event', 'question', 'answer', 'command', 'ack']})

    def test_skills_use_documented_events(self):
        contract = set(self.TYPE.findall((ROOT / 'docs/fabriika-contract.md').read_text()))
        reference = (ROOT / 'skills/using-superpowers/references/events.md').read_text()
        self.assertLessEqual(set(self.TYPE.findall(reference)), contract)
        for path in (ROOT / 'skills').glob('*/SKILL.md'):
            self.assertLessEqual(set(self.TYPE.findall(path.read_text())), contract, path)

    def test_run_end_events_have_an_emitter_and_docs(self):
        types = {'deploy.started', 'deploy.finished', 'run.waiting', 'run.resumed'}
        for doc in ['docs/fabriika-contract.md', 'skills/using-superpowers/references/events.md']:
            self.assertLessEqual(types, set(self.TYPE.findall((ROOT / doc).read_text())), doc)
        emitters = {
            'orchestrator': {'review.verdict', 'run.waiting', 'run.resumed'},
            'finishing-a-development-branch': {'review.verdict', 'deploy.started', 'deploy.finished'},
        }
        for skill, emitted in emitters.items():
            text = (ROOT / f'skills/{skill}/SKILL.md').read_text()
            self.assertLessEqual(emitted, set(self.TYPE.findall(text)), skill)
            self.assertIn('gh pr comment', text, skill)

    def test_observer_started_session_asks_through_the_queue(self):
        def section(path, start, end):
            text = (ROOT / path).read_text()
            self.assertIn(start, text, path)
            return ' '.join(text.split(start, 1)[1].split(end, 1)[0].split())

        ask = section('skills/asking-questions/SKILL.md', '## Where to ask', '\n## ')
        observer, rest = ask.split('1. **A person is present', 1)
        for rule in ['`run: <slug>`', 'bash ../../bin/ask-question', 'not present',
                     'Do not use the interactive question tool', 'prints no id',
                     'read the inbox at each task or phase boundary',
                     'id, one-line question and assumption',
                     '`run.waiting for=question what=<label>`', '`run.waiting for=owner`']:
            self.assertIn(rule, observer)
        # Without an observer the old rule stays.
        self.assertIn('interactive question tool** (`AskUserQuestion` on Claude Code): use it', rest)

        events = 'skills/using-superpowers/references/events.md'
        started = section(events, '## A session that an observer started', '\n## ')
        self.assertIn('question queue', started)
        self.assertIn('`run.waiting for=owner`', started)
        self.assertIn('Without an orchestrator, read the inbox yourself at each task or phase '
                      'boundary, before you ask for an approval, and before `run.finished`', started)
        gate = section('skills/analysis/scope-validation.md', '## Approval gate', '\n## ')
        for rule in ['"Owner decides" items are questions', '`blocking=true`',
                     '`run.waiting for=owner`', 'never with `ask-question`',
                     'An answer file never approves the brief']:
            self.assertIn(rule, gate)
        self.assertIn('A turn that starts after a wait reads the inbox first',
                      section(events, '## Read the inbox', '\n## '))
        for skill in ['orchestrator', 'analysis']:
            text = ' '.join((ROOT / f'skills/{skill}/SKILL.md').read_text().split())
            self.assertRegex(text, r'session that an observer started[^.]*question queue', skill)

    def test_skills_that_emit_gate_on_the_check(self):
        for path in (ROOT / 'skills').glob('*/SKILL.md'):
            text = path.read_text()
            if self.TYPE.search(text):
                self.assertIn('../../bin/emit-event --check', text, path)
                self.assertIn('fabriika: <folder>', text, path)
                self.assertIn('../using-superpowers/references/events.md', text, path)
                for script in re.findall(r'bash (\.\./\.\./bin/[a-z-]+)', text):
                    self.assertTrue((path.parent / script).resolve().is_file(), script)


class IntegrityBehavior(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix='cf-powers-integrity-')
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name) / 'plugin with spaces'
        (self.root / 'bin').mkdir(parents=True)
        (self.root / '.claude-plugin').mkdir()
        (self.root / 'skills/demo').mkdir(parents=True)
        self.checker = self.root / 'bin/check-integrity'
        shutil.copy2(ROOT / 'bin/check-integrity', self.checker)
        self.skill = self.root / 'skills/demo/SKILL.md'
        self.skill.write_text('---\nname: demo\ndescription: Test fixture\n---\n')
        self.baseline = self.root / '.claude-plugin/integrity.sha256'
        digest = hashlib.sha256(self.skill.read_bytes()).hexdigest()
        self.baseline.write_text(f'{digest}  skills/demo/SKILL.md\n')
        self.bash = shutil.which('bash')

    def run_check(self, path=None):
        before = {str(p.relative_to(self.root)): p.read_bytes()
                  for p in self.root.rglob('*') if p.is_file()}
        env = os.environ.copy()
        if path is not None:
            env['PATH'] = str(path)
        result = subprocess.run([self.bash, str(self.checker)], cwd=self.tmp.name,
                                env=env, capture_output=True, timeout=10)
        after = {str(p.relative_to(self.root)): p.read_bytes()
                 for p in self.root.rglob('*') if p.is_file()}
        self.assertEqual(before, after, 'checker must not mutate or repair files')
        return result.returncode

    def test_matching_from_other_cwd(self):
        self.assertEqual(self.run_check(), 0)

    def test_modified_skill_fails(self):
        self.skill.write_text('changed')
        self.assertNotEqual(self.run_check(), 0)

    def test_missing_skill_fails(self):
        self.skill.unlink()
        self.assertNotEqual(self.run_check(), 0)

    def test_missing_baseline_fails(self):
        self.baseline.unlink()
        self.assertNotEqual(self.run_check(), 0)

    def test_no_hash_utility_fails(self):
        empty = Path(self.tmp.name) / 'empty-path'
        empty.mkdir()
        self.assertNotEqual(self.run_check(empty), 0)

    def test_each_available_hash_backend(self):
        for name in ['sha256sum', 'shasum']:
            target = shutil.which(name)
            if not target:
                continue
            with self.subTest(backend=name):
                path = Path(self.tmp.name) / name
                path.mkdir()
                (path / name).symlink_to(target)
                self.assertEqual(self.run_check(path), 0)
                original = self.skill.read_bytes()
                self.skill.write_text('corrupted')
                self.assertNotEqual(self.run_check(path), 0)
                self.skill.write_bytes(original)

if __name__ == '__main__':
    unittest.main(verbosity=2)
