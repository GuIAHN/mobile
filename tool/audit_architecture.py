"""Inventory all Dart dependency directives under lib; no allowlist or baseline."""
from pathlib import Path
from collections import defaultdict
import re
import sys

root = Path(__file__).resolve().parents[1]
files = sorted((root / 'lib').rglob('*.dart'))
directives = re.compile(r'''^\s*(?:import|export|part(?:\s+of)?)\s+['"]([^'"]+)['"]''', re.M)
findings = defaultdict(list)
graph = defaultdict(list)

def feature(path):
    match = re.search(r'^lib/features/([^/]+)/', path)
    return match.group(1) if match else None

for file in files:
    source = file.read_text()
    origin = file.relative_to(root).as_posix()
    for match in directives.finditer(source):
        uri = match.group(1)
        line = source.count('\n', 0, match.start()) + 1
        target = None
        if uri.startswith('package:guiautomotriz_mobile/'):
            target = root / 'lib' / uri.split('/', 1)[1]
        elif not uri.startswith(('dart:', 'package:')):
            target = (file.parent / uri).resolve()
        target_name = target.relative_to(root).as_posix() if target and target.is_relative_to(root) else uri
        graph[origin].append((target_name, line))
        item = (origin, line, uri)
        if target and not target.exists(): findings['Referencias internas inexistentes','Core hacia features fuera de composición (revisión manual)','Invocaciones de repositorio en presentation (revisión manual)'].append(item)
        if feature(origin) and feature(target_name) and feature(origin) != feature(target_name):
            findings['Dependencias entre features'].append(item)
        if '/presentation/' in origin and any(s in target_name for s in ['/data/', '/network/', '/storage/']):
            findings['Infraestructura importada desde presentation'].append(item)
        if '/domain/' in origin and (uri.startswith(('package:flutter', 'package:dio')) or any(s in target_name for s in ['/data/', '/presentation/', '/network/', '/storage/'])):
            findings['Dependencias prohibidas en domain'].append(item)
        if '/data/' in origin and uri.startswith('package:flutter'):
            findings['Flutter importado desde data'].append(item)
        if origin.startswith('lib/shared/') and feature(target_name):
            findings['Shared depende de features'].append(item)
        if origin.startswith('lib/core/') and feature(target_name) and not origin.startswith(('lib/core/composition/', 'lib/core/di/', 'lib/core/router/')):
            findings['Core hacia features fuera de composición (revisión manual)'].append(item)
    if '/presentation/' in origin:
        for match in re.finditer(r'\b(?:_?\w*[Rr]epository|repo)\.\w+\s*\(|ref\.(?:read|watch)\([^\n]*[Rr]epositoryProvider[^\n]*\)\.\w+\s*\(', source):
            findings['Invocaciones de repositorio en presentation (revisión manual)'].append((origin, source.count('\n',0,match.start())+1, source[match.start():source.find('\n',match.start())].strip()))
    if '/domain/' in origin or '/presentation/' in origin:
        for match in re.finditer(r'\b(?:fromJson|toJson)\s*\(', source):
            category = 'JSON en domain' if '/domain/' in origin else 'JSON en presentation (revisión manual)'
            findings[category].append((origin, source.count('\n',0,match.start())+1, source[match.start():source.find('\n',match.start())].strip()))

# Trace indirect dependencies too, including paths hidden behind core/barrel exports.
for file in files:
    origin = file.relative_to(root).as_posix()
    if '/domain/' not in origin: continue
    queue = [(origin, [origin])]
    seen = {origin}
    for node, trail in queue:
        for target, line in graph[node]:
            if target.startswith(('package:flutter', 'package:dio')) or '/presentation/' in target or '/data/' in target:
                if len(trail) > 1:
                    findings['Dependencia indirecta prohibida en domain'].append((origin, 1, ' → '.join(trail[1:]+[target])))
                continue
            if target in graph and target not in seen:
                seen.add(target); queue.append((target, trail+[target]))

categories = ['Dependencias entre features','Infraestructura importada desde presentation','Dependencias prohibidas en domain','Dependencia indirecta prohibida en domain','Flutter importado desde data','Shared depende de features','JSON en domain','JSON en presentation (revisión manual)','Referencias internas inexistentes','Core hacia features fuera de composición (revisión manual)','Invocaciones de repositorio en presentation (revisión manual)']
lines = ['# Inventario global de arquitectura', '',
    f'Barrido reproducible de **{len(files)} archivos Dart** en `lib/`, sin exclusiones por feature ni listas de excepciones. Ejecutar `python3 tool/audit_architecture.py` para actualizarlo. Incluye imports y exports internos y rastreo transitivo de domain. Los puntos de composición en `core/` pueden importar features; no se clasifican por ello como infracciones.', '',
    'Este inventario verifica dependencias y ubicaciones de serialización. No certifica comportamiento en dispositivos, accesibilidad visual completa, seguridad del servidor, rendimiento ni cobertura total. Los casos marcados como revisión manual requieren inspección; una suite aprobada no elimina estos hallazgos.', '', '| Regla | Referencias | Archivos |','|---|---:|---:|']
for category in categories:
    rows=findings[category]
    lines.append(f'| {category} | {len(rows)} | {len(set(r[0] for r in rows))} |')
for category in categories:
    lines += ['', '## '+category, '']
    if not findings[category]: lines += ['Sin hallazgos.']; continue
    lines += ['| Archivo | Dependencia / evidencia |','|---|---|']
    for path,line,uri in findings[category]:
        uri=uri.replace('|','\\|')
        lines.append(f'| [{path}:{line}](../{path}#L{line}) | `{uri}` |')
(root/'docs/pendientes-arquitectura.md').write_text('\n'.join(lines)+'\n')
print(f'{len(files)} Dart files audited')
for category in categories: print(f'{category}: {len(findings[category])}')

if "--check" in sys.argv and any(findings[category] for category in categories):
    raise SystemExit(1)
