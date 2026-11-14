#!/usr/bin/env python3
"""Run real Flutter/API checks against disposable databases on fixed QA ports.

No development databases or existing containers are reused. On every exit,
stop only the containers created by this invocation and the QA API process.
"""
import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import shutil
import signal
import socket
import subprocess
import tempfile
import time
import urllib.request

ROOT = Path(__file__).resolve().parents[2]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--backend', type=Path, default=ROOT.parent / 'GuIA-HN-Backend/backend')
    parser.add_argument('--flutter', default=shutil.which('flutter') or str(Path.home() / 'development/flutter/bin/flutter'))
    parser.add_argument('--e2e-pattern', help='Optional Jest path pattern for diagnosing an HTTP suite')
    parser.add_argument('--backend-suites', action='store_true', help='Also run backend unit, integration and HTTP/WebSocket suites')
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    backend = args.backend.resolve()
    if not (backend / 'node_modules/.bin/prisma').is_file():
        raise SystemExit('Install the backend dependencies from its lockfile first (npm ci).')
    for port in [15432, 27027, 16379, 3407]:
        with socket.socket() as probe:
            if probe.connect_ex(('127.0.0.1', port)) == 0:
                raise SystemExit(f'QA port {port} is busy; no existing service was changed.')
    output = (args.output or Path(tempfile.mkdtemp(prefix='guia-phase7-'))).resolve()
    output.mkdir(parents=True, exist_ok=True)
    runtime = tempfile.TemporaryDirectory(prefix='guia-phase7-api-')
    fixture = Path(runtime.name) / 'fixture.json'
    env = os.environ.copy()
    env.update({
        'NODE_ENV': 'test', 'PROCESS_ROLE': 'worker', 'CI': 'true',
        'OUTBOUND_DELIVERY_MODE': 'simulate', 'PORT': '3407',
        'APP_URL': 'http://127.0.0.1:3407',
        'DATABASE_URL': 'postgresql://phase7:phase7-local-only@127.0.0.1:15432/guia_phase7?schema=public',
        'DIRECT_URL': 'postgresql://phase7:phase7-local-only@127.0.0.1:15432/guia_phase7?schema=public',
        'DATABASE_REPLICA_URL': '',
        'MONGO_URL': 'mongodb://127.0.0.1:27027/guia_phase7?replicaSet=rs0&directConnection=true',
        'REDIS_URL': 'redis://127.0.0.1:16379',
        'JWT_SECRET': 'phase7-isolated-local-qa-only-secret-20261113',
        'MAIL_PROVIDER': 'console', 'FISCAL_PROVIDER': 'console',
        'FIREBASE_PROJECT_ID': '', 'FIREBASE_CLIENT_EMAIL': '', 'FIREBASE_PRIVATE_KEY': '',
        'RESEND_API_KEY': '', 'FISCAL_API_TOKEN': '', 'GOOGLE_PLACES_API_KEY': '',
        'TS_NODE_PROJECT': str(backend / 'tsconfig.json'),
        'PHASE7_BACKEND_ROOT': str(backend), 'PHASE7_FIXTURE_PATH': str(fixture),
    })
    containers = []
    api = None
    api_log = None
    summary = {'startedAt': datetime.now(timezone.utc).isoformat(), 'steps': [], 'success': False}

    def run(name, command, cwd=backend):
        print(name, flush=True)
        with (output / f'{name}.log').open('w') as log:
            result = subprocess.run(command, cwd=cwd, env=env, stdout=log, stderr=subprocess.STDOUT)
        summary['steps'].append({'name': name, 'exitCode': result.returncode})
        if result.returncode:
            raise RuntimeError(f'{name} failed; see {output / (name + ".log")}')

    def docker(*command):
        return subprocess.run(['docker', *command], capture_output=True, text=True, check=True).stdout

    try:
        suffix = f'{os.getpid()}_{int(time.time())}'
        specs = [
            ('pg', ['-p', '127.0.0.1:15432:5432', '-e', 'POSTGRES_USER=phase7', '-e', 'POSTGRES_PASSWORD=phase7-local-only', '-e', 'POSTGRES_DB=guia_phase7', '--tmpfs', '/var/lib/postgresql/data', 'postgis/postgis:16-3.4']),
            ('mongo', ['-p', '127.0.0.1:27027:27017', '--tmpfs', '/data/db', 'mongo:7', '--replSet', 'rs0', '--bind_ip_all']),
            ('redis', ['-p', '127.0.0.1:16379:6379', 'redis:7', '--save', '', '--appendonly', 'no']),
        ]
        for kind, options in specs:
            name = f'guia_phase7_{suffix}_{kind}'
            docker('run', '-d', '--name', name, '--label', 'guia.qa.phase=7', *options)
            containers.append(name)
        pg, mongo, _ = containers
        deadline = time.monotonic() + 60
        while time.monotonic() < deadline:
            try:
                docker('exec', pg, 'pg_isready', '-h', '127.0.0.1', '-U', 'phase7', '-d', 'guia_phase7')
                docker('exec', mongo, 'mongosh', '--quiet', '--eval', 'try { rs.status() } catch(e) { rs.initiate({_id:"rs0",members:[{_id:0,host:"localhost:27017"}]}) }')
                primary = docker('exec', mongo, 'mongosh', '--quiet', '--eval', 'db.hello().isWritablePrimary')
                if 'true' in primary:
                    break
            except subprocess.CalledProcessError:
                pass
            time.sleep(1)
        else:
            raise RuntimeError('Temporary databases did not become ready.')
        run('migrations', [str(backend / 'node_modules/.bin/prisma'), 'migrate', 'deploy'])
        if args.backend_suites or args.e2e_pattern:
            suites = [
                ('unit', 'test/jest-unit.json', []),
                ('integration', 'test/jest-integration.json', ['--testPathPatterns=offers/(offer-edit-race|offer-photos|offer-state-integrity|offer-quantity|store-sellers)|search/(request-edit-after-quote|search-photos)|profiles/dual-account|reports/store-reports|mechanics/mechanic-level']),
                
            ]
            if not args.backend_suites:
                suites = []
            if args.e2e_pattern:
                suites.append(('e2e-diagnosis', 'test/jest-e2e.json', [f'--testPathPatterns={args.e2e_pattern}']))
            else:
                # Each HTTP suite owns destructive fixture cleanup. A separate
                # Jest process also isolates global route metadata and env.
                suites.extend((f'e2e-{p.name.removesuffix(".e2e-spec.ts")}', 'test/jest-e2e.json', ['--runTestsByPath', str(p)])
                    for p in sorted((backend / 'test/e2e').glob('*.e2e-spec.ts')))
            for name, config, extra in suites:
                run(name, [str(backend / 'node_modules/.bin/jest'), '--config', config, '--runInBand', '--forceExit', '--no-cache', '--testTimeout=30000', '--json', f'--outputFile={output / (name + ".json")}', *extra])
        # Run with an isolated working directory so uploads are disposable too.
        loader = str(backend / 'node_modules/ts-node/register/transpile-only')
        api_log = (output / 'api.log').open('w')
        # Combined local API + queue processors; outbound delivery stays simulated.
        api_env = env.copy()
        api = subprocess.Popen(['node', '-r', loader, str(backend / 'src/main.ts')], cwd=runtime.name, env=api_env, stdout=api_log, stderr=subprocess.STDOUT, start_new_session=True)
        deadline = time.monotonic() + 60
        while time.monotonic() < deadline:
            if api.poll() is not None:
                raise RuntimeError(f'QA API stopped; see {output / "api.log"}')
            try:
                with urllib.request.urlopen('http://127.0.0.1:3407/api/health', timeout=2):
                    break
            except Exception:
                time.sleep(1)
        else:
            raise RuntimeError('QA API did not become ready.')
        run('fixture', ['node', str(ROOT / 'tool/phase7/seed_api_fixture.cjs')])
        run('flutter-api', [args.flutter, 'test', '--no-pub', '--dart-define=ENV=production', '--dart-define=API_BASE_URL=http://127.0.0.1:3407/api', 'test/qa/phase7_api_test.dart'], cwd=ROOT)
        summary['success'] = True
    finally:
        if api is not None and api.poll() is None:
            os.killpg(api.pid, signal.SIGTERM)
            try:
                api.wait(timeout=10)
            except subprocess.TimeoutExpired:
                os.killpg(api.pid, signal.SIGKILL)
                api.wait()
        if api_log:
            api_log.close()
        for name in reversed(containers):
            subprocess.run(['docker', 'rm', '-f', '-v', name], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        runtime.cleanup()
        summary['finishedAt'] = datetime.now(timezone.utc).isoformat()
        (output / 'summary.json').write_text(json.dumps(summary, indent=2) + '\n')
        print(f'Evidence: {output}', flush=True)


if __name__ == '__main__':
    main()
