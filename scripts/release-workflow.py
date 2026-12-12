#!/usr/bin/env python3
"""Resolve release inputs and publish only artifacts from the selected commit."""
import glob
import json
import os
import re
import subprocess
import sys


def resolve(env):
    event = env.get('GITHUB_EVENT_NAME', '')
    refType = env.get('GITHUB_REF_TYPE', '')
    refName = env.get('GITHUB_REF_NAME', '')
    version = env.get('INPUT_VERSION', '')
    mode = env.get('INPUT_MODE', '') or 'artifacts'
    if event == 'push' and refType == 'tag':
        if not refName.startswith('v'):
            raise ValueError('Release tags must start with v')
        version = refName[1:]
        mode = 'prerelease' if '-' in version else 'release'
    elif event == 'workflow_dispatch':
        if refType == 'tag' and refName != 'v' + version:
            raise ValueError('Manual version must match the selected tag')
    elif event == 'pull_request':
        version = '0.0.0-ci.' + env['GITHUB_RUN_NUMBER']
        mode = 'artifacts'
    else:
        raise ValueError('Unsupported release event')
    if mode not in ('artifacts', 'prerelease', 'release'):
        raise ValueError('Unknown release mode')
    if not re.fullmatch(r'(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?', version):
        raise ValueError('Version must be MAJOR.MINOR.PATCH[-pre], without v')
    base, _, suffix = version.partition('-')
    if any(part.isdigit() and len(part) > 1 and part.startswith('0') for part in suffix.split('.')):
        raise ValueError('Numeric prerelease identifiers cannot have leading zeroes')
    if mode == 'release' and suffix:
        # A version suffix always denotes a prerelease, even when the operator
        # selected the general release action. Never publish it as stable.
        mode = 'prerelease'
    if mode == 'prerelease' and not suffix:
        raise ValueError('Prerelease mode requires a version suffix (e.g. -preview.1)')
    buildMatch = re.search(r'([0-9]+)$', suffix)
    build = int(buildMatch[1]) if buildMatch else 0
    return dict(version=version, mode=mode, tag='v' + version,
                msiVersion=base + '.' + str(build))


def run(*args):
    return subprocess.check_output(args, text=True, stderr=subprocess.PIPE).strip()


def api(path):
    try:
        return json.loads(run('gh', 'api', path))
    except subprocess.CalledProcessError as error:
        if 'HTTP 404' in error.stderr:
            return None
        raise


def tagCommit(prefix, tag):
    ref = api(prefix + '/git/ref/tags/' + tag)
    if ref is None:
        return None
    target = ref['object']
    # Peel annotated tags; lightweight tags already point to a commit.
    for _ in range(16):
        if target['type'] == 'commit':
            return target['sha']
        if target['type'] != 'tag':
            break
        target = api(prefix + '/git/tags/' + target['sha'])['object']
    raise ValueError('Version tag does not resolve to a commit')


def publish(env, patterns):
    plan = resolve(env)
    if plan['mode'] == 'artifacts':
        raise ValueError('Artifact-only runs cannot publish')
    assets = sorted({path for pattern in patterns for path in glob.glob(pattern)})
    if not assets:
        raise ValueError('No release assets found')
    repo = env['GITHUB_REPOSITORY']
    commit = run('git', 'rev-parse', 'HEAD')
    tag = plan['tag']
    prefix = 'repos/' + repo
    target = tagCommit(prefix, tag)
    if target and target != commit:
        raise ValueError('Version tag points to a different commit')
    if not target and env['GITHUB_EVENT_NAME'] != 'workflow_dispatch':
        raise ValueError('Tag-triggered release requires an existing tag')
    release = api(prefix + '/releases/tags/' + tag)
    prerelease = plan['mode'] == 'prerelease'
    if release and (release['draft'] or release['prerelease'] != prerelease):
        raise ValueError('Existing release has a different publication state')
    if not release:
        args = ['gh', 'release', 'create', tag, '-R', repo, '--target', commit,
                '--title', 'Moislang ' + plan['version'], '--generate-notes']
        if prerelease:
            args += ['--prerelease', '--latest=false']
        run(*args)
    target = tagCommit(prefix, tag)
    if target != commit:
        raise ValueError('Published tag does not match the built commit')
    run('gh', 'release', 'upload', tag, '-R', repo, '--clobber', *assets)


if __name__ == '__main__':
    try:
        if sys.argv[1] == 'resolve':
            plan = resolve(os.environ)
            with open(os.environ['GITHUB_OUTPUT'], 'a', encoding='utf-8') as output:
                output.write(''.join(f'{key}={value}\n' for key, value in plan.items()))
        elif sys.argv[1] == 'publish':
            publish(os.environ, sys.argv[2:])
        else:
            raise ValueError('Expected resolve or publish')
    except (ValueError, subprocess.CalledProcessError) as error:
        print(f'::error::{error}', file=sys.stderr)
        if isinstance(error, subprocess.CalledProcessError) and error.stderr:
            diagnostic = error.stderr
            token = os.environ.get('GH_TOKEN', '')
            if token:
                diagnostic = diagnostic.replace(token, '***')
            print(diagnostic.rstrip(), file=sys.stderr)
        sys.exit(1)
