#!/usr/bin/env python3
"""Check the shared release caller and its credential-free adapters."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parent.parent


def workflow(name):
    return json.loads(subprocess.check_output([
        'ruby', '-rpsych', '-rjson', '-e',
        'puts JSON.generate(Psych.safe_load(File.read(ARGV[0])))',
        str(ROOT / '.github/workflows' / name)], text=True))


WORKFLOW = workflow('release.yml')
CALLER = WORKFLOW['jobs']['release']
BINARY = CALLER['with']['binary-name']
VERSION = WORKFLOW['true']['workflow_dispatch']['inputs']['version']['default']


class PagesWorkflowTests(unittest.TestCase):
    def test_deploy_waits_for_the_site_artifact(self):
        jobs = workflow('pages.yml')['jobs']
        deploy = jobs['deploy']
        self.assertEqual(deploy.get('needs'), 'build')
        self.assertEqual(deploy['environment']['name'], 'github-pages')
        self.assertTrue(any(step.get('uses', '').startswith('actions/deploy-pages@') for step in deploy['steps']))
        build = jobs['build']
        self.assertEqual(build['permissions'], {'contents': 'read'})
        upload, = [step for step in build['steps'] if step.get('uses', '').startswith('actions/upload-pages-artifact@')]
        self.assertEqual(upload['with']['path'], 'dist/docs-site')


class ReleaseCallerTests(unittest.TestCase):
    def test_shared_boundary(self):
        self.assertRegex(CALLER['uses'],
                         r'^openclaw/release-workflows/\.github/workflows/release-swift-cli\.yml@[0-9a-f]{40}$')
        for name in ['include-helper', 'include-linux', 'require-resource-bundles']:
            self.assertIs(CALLER['with'][name], False)
        self.assertIs(CALLER['with']['macos-arm64-only'], True)
        self.assertEqual(CALLER['with']['macos-build-script'], 'scripts/build-release.sh')
        self.assertIs(CALLER['with']['require-signed-tag'], True)
        self.assertEqual(CALLER['with']['ci-check-events'], '["push"]')
        self.assertEqual(CALLER['with']['repository-type'], 'openclaw')
        self.assertEqual(CALLER['with']['binary-identifier'], 'com.steipete.' + BINARY)
        self.assertEqual(CALLER['with']['macos-archive-name'], BINARY + '-macos.zip')
        self.assertEqual(CALLER['with']['macos-runner'], 'xcode-27')
        self.assertEqual(CALLER['with']['verify-arm64-runner'], 'xcode-27')
        self.assertEqual(CALLER['with']['minimum-macos-version'], 26)
        self.assertTrue(WORKFLOW['true']['workflow_dispatch']['inputs']['dry_run']['default'])
        self.assertEqual(CALLER['needs'], 'policy')
        for obsolete in ['release-source.cjs', 'release-source.test.cjs', 'verify-ci-release.py',
                         'test-release-keychain.py', 'test-release-architecture.sh']:
            self.assertFalse((ROOT / 'scripts' / obsolete).exists(), obsolete)

    def test_dispatch_policy(self):
        source = WORKFLOW['jobs']['policy']['steps'][0]['run']
        for event, dry, expected in [('workflow_dispatch', 'true', 0),
                                     ('workflow_dispatch', 'false', 1), ('push', '', 0)]:
            result = subprocess.run(['bash', '-c', source], env=dict(os.environ, EVENT=event, DRY_RUN=dry),
                                    capture_output=True)
            self.assertEqual(result.returncode, expected)

    def test_version_metadata(self):
        script = str(ROOT / 'scripts/check-release-version.sh')
        self.assertEqual(subprocess.run([script, 'v' + VERSION], capture_output=True).returncode, 0)
        self.assertNotEqual(subprocess.run([script, 'v999.0.0'], capture_output=True).returncode, 0)

    def test_release_preparation_keeps_unreleased_section(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            for name in ['scripts/check-release-version.sh', 'scripts/release.py', 'Sources/swabble/Version.swift']:
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                shutil.copy(ROOT / name, root / name)
            notes = f'## {VERSION} - 2026-12-21\n\n- Fix\n'
            heading = '## Unreleased\n\n'
            for sections in (notes, notes + heading, heading + heading + notes):
                with self.subTest(sections=sections):
                    (root / 'CHANGELOG.md').write_text('# Changelog\n\n' + sections)
                    result = subprocess.run([root / 'scripts/check-release-version.sh', VERSION],
                                            capture_output=True, text=True)
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn('Unreleased', result.stderr)

    def test_new_artifact_cannot_claim_a_historical_version(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            lipo = root / 'lipo'
            lipo.write_text('#!/bin/bash\necho "arm64 extra"\n')
            lipo.chmod(0o755)
            for version, error in [('0.1.0', 'Unexpected historical binary'), ('0.1.1', 'Unexpected historical binary'),
                                   (VERSION, 'Expected arm64 only')]:
                with self.subTest(version=version):
                    result = subprocess.run([ROOT / 'scripts/verify-macos-binary.sh', lipo, version],
                                            env={'PATH': os.environ['PATH'], 'LIPO_BIN': str(lipo)},
                                            capture_output=True, text=True)
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn(error, result.stderr)

    def test_output_directory_adapter(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'scripts').mkdir()
            (root / 'tools').mkdir()
            for name in ['build-release.sh', 'build-macos-arm64.sh', 'check-macos-artifact.sh', 'release.py']:
                shutil.copy(ROOT / 'scripts' / name, root / 'scripts' / name)
            (root / 'Sources/swabble').mkdir(parents=True)
            shutil.copy(ROOT / 'Sources/swabble/Version.swift', root / 'Sources/swabble/Version.swift')
            swift = root / 'tools/swift'
            swift.write_text("""#!/bin/bash
set -eu
[[ "$MACOSX_DEPLOYMENT_TARGET" == 26.0 ]]
[[ "$*" == *" --arch arm64 "* ]]
[[ "$*" != *" --arch "*" --arch "* ]]
if [[ "$*" == *"--show-bin-path"* ]]; then
  echo "$PWD/.build"
else
  mkdir -p .build
  printf synthetic > .build/swabble
  chmod +x .build/swabble
fi
""")
            swift.chmod(0o755)
            lipo = root / 'tools/lipo'
            lipo.write_text('#!/bin/bash\n[[ "$1" == -archs ]] || exit 1\necho "${TEST_ARCHS:-arm64}"\n')
            lipo.chmod(0o755)
            xcode = root / 'tools/xcodebuild'
            xcode.write_text('#!/bin/bash\necho "Xcode ${TEST_XCODE_VERSION:-27.0}"\n')
            xcode.chmod(0o755)
            output = root / 'output with spaces'
            subprocess.run([str(root / 'scripts/build-release.sh')], check=True,
                           env=dict(os.environ, OUTPUT_DIR=str(output), PATH=str(root / 'tools') + ':' + os.environ['PATH']))
            binary = output / BINARY
            self.assertEqual(binary.read_text(), 'synthetic')
            self.assertTrue(os.access(binary, os.X_OK))
            for archs in ['arm64 extra', 'extra', 'arm64e']:
                with self.subTest(archs=archs):
                    result = subprocess.run([str(root / 'scripts/build-release.sh')], capture_output=True,
                                            env=dict(os.environ, OUTPUT_DIR=str(output), TEST_ARCHS=archs,
                                                     PATH=str(root / 'tools') + ':' + os.environ['PATH']))
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn(b'Expected arm64 only', result.stderr)
            result = subprocess.run([str(root / 'scripts/build-release.sh')], capture_output=True,
                                    env=dict(os.environ, OUTPUT_DIR=str(output), TEST_XCODE_VERSION='26.0',
                                             PATH=str(root / 'tools') + ':' + os.environ['PATH']))
            self.assertNotEqual(result.returncode, 0)


if __name__ == '__main__':
    unittest.main()
