#!/usr/bin/env python3
"""Offline regression tests: never contact GitHub or publish releases."""
import importlib.util
from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import patch

sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location('releaseWorkflow', Path(__file__).with_name('release-workflow.py'))
workflow = importlib.util.module_from_spec(spec)
spec.loader.exec_module(workflow)


def environment(version='1.2.3', mode='release', **changes):
    env = dict(GITHUB_EVENT_NAME='workflow_dispatch', GITHUB_REF_TYPE='branch',
               GITHUB_REF_NAME='master', GITHUB_REPOSITORY='example/repo',
               INPUT_VERSION=version, INPUT_MODE=mode, GITHUB_RUN_NUMBER='42')
    env.update(changes)
    return env


class ReleaseTests(unittest.TestCase):
    def testManualModes(self):
        for version, mode in [('1.2.3', 'release'), ('1.2.3-rc.2', 'prerelease'),
                              ('1.2.3', 'artifacts'), ('1.2.3-rc.2', 'artifacts')]:
            with self.subTest(version=version, mode=mode):
                result = workflow.resolve(environment(version, mode))
                self.assertEqual(result['mode'], mode)
                self.assertEqual(result['tag'], 'v' + version)
        self.assertEqual(workflow.resolve(environment('1.2.3-rc.2', 'prerelease'))['msiVersion'], '1.2.3.2')

    def testRejectInvalidInputs(self):
        for version, mode in [('1.2.3', 'prerelease'),
                              ('v1.2.3', 'release'), ('01.2.3', 'release'),
                              ('1.2.3-rc..1', 'prerelease'), ('1.2.3-01', 'prerelease'),
                              ('1.2.3\n', 'release'), ('$(id)', 'release'),
                              ('', 'release'), ('1.2.3', 'invalid')]:
            with self.subTest(version=version, mode=mode), self.assertRaises(ValueError):
                workflow.resolve(environment(version, mode))

    def testEventBoundaries(self):
        for tag, mode in [('v1.2.3', 'release'), ('v1.2.3-rc.1', 'prerelease')]:
            result = workflow.resolve(environment('', '', GITHUB_EVENT_NAME='push', GITHUB_REF_TYPE='tag', GITHUB_REF_NAME=tag))
            self.assertEqual(result['mode'], mode)
        result = workflow.resolve(environment(GITHUB_EVENT_NAME='pull_request'))
        self.assertEqual((result['mode'], result['version']), ('artifacts', '0.0.0-ci.42'))
        with self.assertRaises(ValueError):
            workflow.resolve(environment(GITHUB_REF_TYPE='tag', GITHUB_REF_NAME='v9.9.9'))
        result = workflow.resolve(environment(mode='artifacts', GITHUB_REF_TYPE='tag', GITHUB_REF_NAME='v1.2.3'))
        self.assertEqual(result['mode'], 'artifacts')
        with self.assertRaises(ValueError):
            workflow.resolve(environment(GITHUB_EVENT_NAME='push'))

    def publishWith(self, env, responses):
        calls = []
        def fakeRun(*args):
            calls.append(args)
            return 'commit123' if args[0] == 'git' else ''
        with patch.object(workflow, 'run', side_effect=fakeRun), \
             patch.object(workflow, 'api', side_effect=responses), \
             patch.object(workflow.glob, 'glob', return_value=['dist/archive.zip']):
            workflow.publish(env, ['dist/*'])
        return calls

    def testCreateAtExactCommit(self):
        for version, mode in [('1.2.3', 'release'), ('1.2.3-rc.1', 'prerelease')]:
            calls = self.publishWith(environment(version, mode), [None, None, {'object': {'type': 'commit', 'sha': 'commit123'}}])
            create = next(c for c in calls if c[:3] == ('gh', 'release', 'create'))
            self.assertEqual(create[create.index('--target') + 1], 'commit123')
            self.assertEqual('--prerelease' in create, mode == 'prerelease')
            self.assertEqual('--latest=false' in create, mode == 'prerelease')
            self.assertEqual(calls[-1][:3], ('gh', 'release', 'upload'))

    def testRerunExistingRelease(self):
        calls = self.publishWith(environment(), [{'object': {'type': 'commit', 'sha': 'commit123'}}, {'draft': False, 'prerelease': False}, {'object': {'type': 'commit', 'sha': 'commit123'}}])
        self.assertFalse(any(c[:3] == ('gh', 'release', 'create') for c in calls))
        self.assertEqual(calls[-1][:3], ('gh', 'release', 'upload'))

    def testReleaseWithPreviewSuffix(self):
        env = environment('0.1.0-preview.5', 'release')
        for refType in ('branch', 'tag'):
            with self.subTest(refType=refType):
                env['GITHUB_REF_TYPE'] = refType
                env['GITHUB_REF_NAME'] = 'v0.1.0-preview.5' if refType == 'tag' else 'master'
                self.assertEqual(workflow.resolve(env), dict(
                    version='0.1.0-preview.5', mode='prerelease',
                    tag='v0.1.0-preview.5', msiVersion='0.1.0.5'))
        calls = self.publishWith(env, [None, None, {'object': {'type': 'commit', 'sha': 'commit123'}}])
        create = next(c for c in calls if c[:3] == ('gh', 'release', 'create'))
        self.assertIn('--prerelease', create)
        self.assertIn('--latest=false', create)

    def testConflictsNeverUpload(self):
        for responses in [[{'object': {'type': 'commit', 'sha': 'wrong'}}],
                          [{'object': {'type': 'commit', 'sha': 'commit123'}}, {'draft': False, 'prerelease': True}],
                          [{'object': {'type': 'commit', 'sha': 'commit123'}}, {'draft': True, 'prerelease': False}],
                          [None, None, {'object': {'type': 'commit', 'sha': 'racedCommit'}}]]:
            with self.subTest(responses=responses), \
                 patch.object(workflow, 'run', return_value='commit123') as command, \
                 patch.object(workflow, 'api', side_effect=responses), \
                 patch.object(workflow.glob, 'glob', return_value=['dist/archive.zip']):
                with self.assertRaises(ValueError):
                    workflow.publish(environment(), ['dist/*'])
                self.assertFalse(any(c.args[:3] == ('gh', 'release', 'upload') for c in command.call_args_list))

    def testNoPublicationWithoutAssetsOrPermission(self):
        for env, assets in [(environment(mode='artifacts'), ['dist/a']), (environment(), [])]:
            with patch.object(workflow, 'run') as command, patch.object(workflow.glob, 'glob', return_value=assets):
                with self.assertRaises(ValueError):
                    workflow.publish(env, ['dist/*'])
                command.assert_not_called()

    def testApiErrorsFailClosed(self):
        for status in (403, 500):
            error = subprocess.CalledProcessError(1, 'gh', stderr=f'HTTP {status}')
            with patch.object(workflow, 'run', side_effect=error), self.assertRaises(subprocess.CalledProcessError):
                workflow.api('repos/example/repo/releases/tags/v1.2.3')
        with patch.object(workflow, 'run', side_effect=subprocess.CalledProcessError(1, 'gh', stderr='HTTP 404')):
            self.assertIsNone(workflow.api('missing'))

    def testAnnotatedTags(self):
        with patch.object(workflow, 'api', side_effect=[
                {'object': {'type': 'tag', 'sha': 'annotation'}},
                {'object': {'type': 'commit', 'sha': 'commit123'}}]) as api:
            self.assertEqual(workflow.tagCommit('repos/example/repo', 'v1.2.3'), 'commit123')
            self.assertEqual(api.call_args.args[0], 'repos/example/repo/git/tags/annotation')
        with patch.object(workflow, 'api', return_value={'object': {'type': 'tree', 'sha': 'tree'}}):
            with self.assertRaises(ValueError):
                workflow.tagCommit('repos/example/repo', 'v1.2.3')

    def testMissingTagOnPush(self):
        with patch.object(workflow, 'run', return_value='commit123') as command, \
             patch.object(workflow, 'api', return_value=None), \
             patch.object(workflow.glob, 'glob', return_value=['dist/archive.zip']):
            with self.assertRaises(ValueError):
                workflow.publish(environment(GITHUB_EVENT_NAME='push', GITHUB_REF_TYPE='tag', GITHUB_REF_NAME='v1.2.3'), ['dist/*'])
            self.assertFalse(any(c.args[0] == 'gh' for c in command.call_args_list))


if __name__ == '__main__':
    unittest.main()
