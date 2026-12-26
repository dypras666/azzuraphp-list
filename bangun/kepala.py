# Mencetak pemberitahuan hak cipta yang hanya ditulis di dalam berkas sumber, bukan di berkas lisensi tersendiri. Yang bunyinya sama dicetak sekali.
# Pakai: python3 -I kepala.py <folder sumber>
import os, re, sys
akar, isi = sys.argv[1], {}
for folder, dalam, berkas in os.walk(akar):
    dalam[:] = sorted(d for d in dalam if d not in ('tests', 'test', 'testing', 'win32', 'examples', 'apps', 'docs'))
    for nama in sorted(berkas):
        if not nama.endswith(('.c', '.h', '.S', '.cc', '.cpp', '.hpp', '.re', '.y', '.l', '.def')): continue
        jalur = os.path.join(folder, nama)
        if os.path.islink(jalur): continue
        teks = open(jalur, encoding='utf-8', errors='replace').read()
        for k in re.findall(r'^[ \t]*/\*.*?\*/|(?:^[ \t]*//[^\n]*\n)+', teks, re.S | re.M):
            # Kalimat libxml2 dan SQLite ini bukan pemberitahuan: yang satu menunjuk berkas lisensinya, yang lain menyatakan domain publik.
            if not re.search(r'copyright|public domain|permission to use|all rights reserved|retain this notice', re.sub(r'(@copyright )?see copyright for the status|the author disclaims copyright', '', k, flags=re.I), re.I): continue
            # Berkas PHP, Zend, apcu, dan redis sendiri memakai PHP License atau Zend Engine License, yang teksnya sudah dicetak.
            if re.search(r'of the (PHP|Zend) license', k, re.I) and not re.search(r'permission|redistribut', k, re.I): continue
            baris = [re.sub(r'^\s*(/?\*+/?|//+!?)\s?|\s*\*+/\s*$', '', b).rstrip() for b in k.splitlines()]
            bersih = '\n'.join(baris).strip('\n')
            kunci = re.sub(r'\W+', ' ', bersih).strip().lower()
            isi.setdefault(kunci, (bersih, []))[1].append(os.path.relpath(jalur, akar))
for bersih, asal in isi.values(): print(f"\n======== {asal[0]}{f' dan {len(asal) - 1} berkas lain' if len(asal) > 1 else ''}\n\n{bersih}")
