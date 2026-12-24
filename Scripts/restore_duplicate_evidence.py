#!/usr/bin/env python3
"""Restore only byte-identical evidence copies omitted from the compact ZIP."""
import hashlib,json,shutil,tarfile
from pathlib import Path
R=Path(__file__).resolve().parents[1]
def digest(p):
    h=hashlib.sha256()
    with p.open('rb') as f:
        for b in iter(lambda:f.read(1<<20),b''): h.update(b)
    return h.hexdigest()
def path(n):
    p=(R/n).resolve()
    if not p.is_relative_to(R.resolve()):raise ValueError("Unsafe path "+n)
    return p
def restore():
    manifest=R/'DUPLICATE_EVIDENCE.json'
    if not manifest.exists():return
    doc=json.loads(manifest.read_text())
    for entry in doc.get('history_payloads',[]):
        src=path(entry['path'])
        if not src.is_file() or digest(src)!=entry['sha256']:raise ValueError('Invalid history payload')
        expected=entry['members'];seen=set()
        with tarfile.open(src,'r|xz') as tar:
            for member in tar:
                if not member.isfile() or member.name not in expected or member.name in seen:raise ValueError('Unexpected history member '+member.name)
                seen.add(member.name);dest=path(member.name);dest.parent.mkdir(parents=True,exist_ok=True)
                if dest.exists():
                    if digest(dest)!=expected[member.name]:raise ValueError('Conflicting history '+member.name)
                    continue
                tmp=dest.with_name(dest.name+'.restore_tmp')
                with tar.extractfile(member) as f,tmp.open('wb') as g:shutil.copyfileobj(f,g)
                if digest(tmp)!=expected[member.name]:tmp.unlink();raise ValueError('History hash mismatch '+member.name)
                tmp.replace(dest)
        if seen!=set(expected):raise ValueError('Missing history entries')
    rows=doc['exact_duplicates']
    for row in rows:
        src=path(row['source']);dest=path(row['destination'])
        if not src.is_file() or digest(src)!=row['sha256']:raise ValueError("Invalid canonical evidence: "+row['source'])
        if dest.exists():
            if digest(dest)!=row['sha256']:raise ValueError("Conflicting existing evidence: "+row['destination'])
            continue
        dest.parent.mkdir(parents=True,exist_ok=True)
        tmp=dest.with_name(dest.name+'.restore_tmp')
        shutil.copy2(src,tmp)
        if digest(tmp)!=row['sha256']:tmp.unlink();raise ValueError("Copy mismatch "+row['destination'])
        tmp.replace(dest)
    for row in doc.get('spef_date_replacements',[]):
        src=path(row['source']);dest=path(row['destination'])
        if not src.is_file() or digest(src)!=row['source_sha256']:raise ValueError('Invalid SPEF source')
        if dest.exists():
            if digest(dest)!=row['sha256']:raise ValueError('Conflicting SPEF evidence')
            continue
        before=row['source_date'].encode();after=row['target_date'].encode()
        if not before.startswith(b'*DATE ') or not after.startswith(b'*DATE ') or b'\n' in before+after:
            raise ValueError('Unsafe SPEF date patch')
        data=src.read_bytes()
        if data.count(before)!=1:raise ValueError('Unexpected SPEF DATE')
        dest.parent.mkdir(parents=True,exist_ok=True)
        tmp=dest.with_name(dest.name+'.restore_tmp')
        tmp.write_bytes(data.replace(before,after,1))
        if digest(tmp)!=row['sha256']:tmp.unlink();raise ValueError('SPEF date patch mismatch')
        tmp.replace(dest)
    print(f'PASS {len(rows)} duplicate evidence paths restored/verified (identical SHA-256).')
    print(f"PASS {len(doc.get('spef_date_replacements',[]))} exact SPEF DATE reconstruction(s).")
if __name__=='__main__':restore()
