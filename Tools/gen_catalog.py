#!/usr/bin/env python3
"""Gera Sources/G2NuKit/Catalog.generated.swift a partir dos recursos do
Edit&Share legado (Module.xml + arquivos .zrc da pasta resources/G2Nu).

Uso: python3 Tools/gen_catalog.py "<caminho>/ZOOM Edit&Share.app/Contents/Resources/resources/G2Nu"
"""
import os, sys, json, xml.etree.ElementTree as ET

SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(__file__), '..', 'Sources', 'G2NuKit', 'Catalog.generated.swift')

# Ordem/índice dos módulos no buffer de edição e no SysEx 0x31 (verificado no aparelho).
MODULES = [(1, 'COMP'), (2, 'EFX'), (3, 'ZNR'), (4, 'DRIVE'), (5, 'EQ'), (6, 'CAB'), (7, 'MOD'), (8, 'DELAY'), (9, 'REVERB')]

def load_zrc(path):
    raw = open(path, 'rb').read()
    s = raw.find(b'<?xml'); e = raw.find(b'</TypeInfo>', s)
    root = ET.fromstring(raw[s:e + len('</TypeInfo>')].decode('utf-8', 'replace'))
    params = {}
    for c in root.iter('Ctrl'):
        prm = int(c.get('prm'))
        kind = (c.findtext('Type') or '')
        name = c.findtext('PrmName')
        if prm < 2 or not name or kind == 'Led':
            continue
        table = [x.text or '' for x in c.findall('PrmTable/String')]
        mx = c.findtext('DspMax')
        mx = int(mx) if mx else (len(table) - 1 if table else 1)
        off = int(c.findtext('PrmOffset') or 0)
        params.setdefault(prm, dict(prm=prm, name=name, max=mx, offset=off, table=table if len(table) == mx + 1 else []))
    return [params[k] for k in sorted(params)]

files = {f.lower(): f for f in os.listdir(SRC)}
mx = ET.parse(os.path.join(SRC, 'Module.xml')).getroot()

def swift_str(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'

lines = ['// Gerado por Tools/gen_catalog.py — não editar à mão.', '', 'public extension EffectCatalog {', '    static let modules: [ModuleDef] = [']
for idx, key in MODULES:
    lines.append(f'        ModuleDef(index: {idx}, key: {swift_str(key)}, types: [')
    for t in mx.find(key):
        f = files.get((t.text + '.zrc').lower())
        ps = load_zrc(os.path.join(SRC, f)) if f else []
        plist = ', '.join(
            f'ParamDef(prm: {p["prm"]}, name: {swift_str(p["name"])}, max: {p["max"]}, offset: {p["offset"]}'
            + (f', table: [{", ".join(swift_str(x) for x in p["table"])}]' if p['table'] else '') + ')'
            for p in ps)
        lines.append(f'            EffectType(name: {swift_str(t.get("name"))}, params: [{plist}]),')
    lines.append('        ]),')
lines += ['    ]', '', '    static let pedalTargets: [String] = [' + ', '.join(swift_str(t.get('name')) for t in mx.find('FP')) + ']', '}', '']
open(OUT, 'w').write('\n'.join(lines))
print('ok ->', os.path.abspath(OUT))
