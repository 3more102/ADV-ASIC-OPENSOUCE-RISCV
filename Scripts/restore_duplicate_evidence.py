#!/usr/bin/env python3
"""Restore only byte-identical evidence copies omitted from the compact ZIP."""
import hashlib,json,shutil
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
    rows=json.loads(manifest.read_text())['exact_duplicates']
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
    print(f'PASS {len(rows)} duplicate evidence paths restored/verified (identical SHA-256).')
if __name__=='__main__':restore()
