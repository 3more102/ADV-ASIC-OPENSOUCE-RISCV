#!/usr/bin/env python3
"""Restore exact evidence copies and hash-pinned reference-dictionary deltas."""
import hashlib,json,shutil,tarfile,subprocess,gzip,tempfile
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
    # Lossless reference-dictionary patches for closely related new native
    # data. Every source, patch and exact reconstructed output is hash-pinned.
    deltas=doc.get('delta_restorations',[])
    for row in deltas:
        src=path(row['source']);patch=path(row['patch']);dest=path(row['destination'])
        if not src.is_file() or digest(src)!=row['source_sha256']:raise ValueError('Invalid delta source '+row['source'])
        if not patch.is_file() or digest(patch)!=row['patch_sha256']:raise ValueError('Invalid compressed delta '+row['patch'])
        if dest.exists():
            if dest.stat().st_size!=row['size_bytes'] or digest(dest)!=row['sha256']:raise ValueError('Conflicting delta evidence '+row['destination'])
            continue
        dest.parent.mkdir(parents=True,exist_ok=True)
        tmp=dest.with_name(dest.name+'.restore_tmp')
        try:
            if shutil.which('zstd'):
                with tmp.open('wb') as f:
                    subprocess.run(['zstd','-q','-d','--stdout','--patch-from='+str(src),str(patch)],stdout=f,check=True)
            else:
                try:import zstandard as zstd
                except ImportError as e:raise RuntimeError('Install open-source zstd CLI or Python zstandard for exact delta restoration') from e
                dictionary=zstd.ZstdCompressionDict(src.read_bytes(),dict_type=zstd.DICT_TYPE_RAWCONTENT)
                with patch.open('rb') as a,tmp.open('wb') as b:
                    reader=zstd.ZstdDecompressor(dict_data=dictionary).stream_reader(a)
                    with reader:
                        remaining=row['size_bytes']
                        while True:
                            chunk=reader.read(min(1<<20,remaining+1))
                            if not chunk:break
                            remaining-=len(chunk)
                            if remaining<0:raise ValueError('Delta exceeds expected size')
                            b.write(chunk)
            if tmp.stat().st_size!=row['size_bytes'] or digest(tmp)!=row['sha256']:raise ValueError('Exact delta verification failed '+row['destination'])
            tmp.replace(dest)
        finally:
            if tmp.exists():tmp.unlink()
    # Preserve original gzip archive bytes via a hash-pinned delta of its
    # decompressed tar plus the exact original deterministic GNU gzip recipe.
    # A compressor/version that produces differing bytes is rejected.
    gzip_deltas=doc.get('gzip_archive_restorations',[])
    if gzip_deltas:
        if not shutil.which('gzip'):
            raise RuntimeError('Install GNU gzip (original recipe gzip 1.13 -n -6) for exact archive restoration')
        with tempfile.TemporaryDirectory(prefix='riscv_gzip_restore_') as cache:
            cache=Path(cache);bases={}
            for row in gzip_deltas:
                src=path(row['source']);patch=path(row['patch']);dest=path(row['destination'])
                if not src.is_file() or digest(src)!=row['source_sha256']:raise ValueError('Invalid gzip delta source')
                if not patch.is_file() or digest(patch)!=row['patch_sha256']:raise ValueError('Invalid gzip delta patch')
                if dest.exists():
                    if dest.stat().st_size!=row['size_bytes'] or digest(dest)!=row['sha256']:raise ValueError('Conflicting gzip archive')
                    continue
                if src not in bases:
                    base=cache/(row['source_sha256']+'.tar')
                    with gzip.open(src,'rb') as f,base.open('wb') as g:shutil.copyfileobj(f,g)
                    if digest(base)!=row['base_tar_sha256']:raise ValueError('Invalid reference tar')
                    bases[src]=base
                base=bases[src];raw=cache/'target.tar'
                if shutil.which('zstd'):
                    with raw.open('wb') as f:subprocess.run(['zstd','-q','-d','--stdout','--patch-from='+str(base),str(patch)],stdout=f,check=True)
                else:
                    try:import zstandard as zstd
                    except ImportError as e:raise RuntimeError('Install zstd CLI or Python zstandard') from e
                    dictionary=zstd.ZstdCompressionDict(base.read_bytes(),dict_type=zstd.DICT_TYPE_RAWCONTENT)
                    with patch.open('rb') as f,raw.open('wb') as g:
                        with zstd.ZstdDecompressor(dict_data=dictionary).stream_reader(f) as stream:shutil.copyfileobj(stream,g)
                if raw.stat().st_size!=row['target_tar_size'] or digest(raw)!=row['target_tar_sha256']:raise ValueError('Invalid reconstructed tar')
                dest.parent.mkdir(parents=True,exist_ok=True)
                tmp=dest.with_name(dest.name+'.restore_tmp')
                try:
                    with tmp.open('wb') as f:subprocess.run(['gzip','-n','-6','-c',str(raw)],stdout=f,check=True)
                    if tmp.stat().st_size!=row['size_bytes'] or digest(tmp)!=row['sha256']:raise ValueError('GNU gzip recipe does not reproduce exact original bytes')
                    tmp.replace(dest)
                finally:
                    if tmp.exists():tmp.unlink()
                    if raw.exists():raw.unlink()
    if doc.get('png_filter_restorations'):
        from restore_png_evidence import restore_png_records
        restore_png_records(R,doc['png_filter_restorations'])
    print(f'PASS {len(gzip_deltas)} exact gzip archive reconstruction(s).')
    print(f'PASS {len(deltas)} reference-dictionary delta restoration(s).')
    print(f'PASS {len(rows)} duplicate evidence paths restored/verified (identical SHA-256).')
    print(f"PASS {len(doc.get('spef_date_replacements',[]))} exact SPEF DATE reconstruction(s).")
if __name__=='__main__':restore()
