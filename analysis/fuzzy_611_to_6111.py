import configparser, re, os, glob, sys

CFG = r"analysis/reference/genp-4.2.2-release/v4.2.2/GenP/config.ini"
cp = configparser.ConfigParser(interpolation=None); cp.optionxform = str; cp.read(CFG, encoding="utf-8-sig")
patches = dict(cp.items("Patches")); custom = dict(cp.items("CustomPatterns"))

files_6110 = {p: os.path.basename(p).split("__",1)[1].lower() for p in glob.glob("analysis/cc6110/extracted/*")}
files_6111 = {p: os.path.basename(p).split("__",1)[1].lower() for p in glob.glob("analysis/cc6111/extracted/*")}

def rx(pat_hex):
    out=[]
    for i in range(0,len(pat_hex),2):
        h=pat_hex[i:i+2]
        out.append(b"." if h=="??" else re.escape(bytes([int(h,16)])))
    return re.compile(b"".join(out), re.DOTALL)

def fixed_runs(pat_hex):
    runs=[]; cur=b""
    for i in range(0,len(pat_hex),2):
        h=pat_hex[i:i+2]
        if h=="??":
            if len(cur)>=3: runs.append(cur)
            cur=b""
        else:
            cur+=bytes([int(h,16)])
    if len(cur)>=3: runs.append(cur)
    return runs

# only files/patterns relevant to CC
for name in ["appspanelbl.dll","containerbl.dll","hdpim.dll"]:
    pats=[p.strip().strip('"') for p in custom[name].split(",") if p.strip().strip('"')]
    # pick 6.11.0 file matching this name (use all)
    for p6110,target in files_6110.items():
        if target != name: continue
        data0=open(p6110,"rb").read()
        print("########",name,"6.11.0 file",os.path.basename(p6110))
        for pname in pats:
            s,r=[x.strip().strip('"') for x in patches[pname].split("|",1)]
            m=list(rx(s).finditer(data0))
            if not m:
                continue
            print(f"\n== {pname}  search len={len(s)//2} matches6110={len(m)} at {[x.start() for x in m][:5]}")
            print("   orig:",data0[m[0].start():m[0].end()].hex().upper())
            # candidate 6.11.1 files with same name, or all files if moved
            for p6111,target2 in files_6111.items():
                data1=open(p6111,"rb").read()
                runs=fixed_runs(s)
                if not runs:
                    print("   no fixed runs"); continue
                hit_lists=[]
                for run in runs:
                    hits=[x.start() for x in re.finditer(re.escape(run),data1)]
                    if hits: hit_lists.append((run.hex().upper(),hits))
                if not hit_lists: continue
                # best cluster offsets
                candidates={}
                for rh,hits in hit_lists:
                    for h in hits[:50]:
                        candidates.setdefault(h,0); candidates[h]+=1
                # score each hit by number of run hits within +/- pattern length
                best=[]
                all_hits=sorted([h for rh,hits in hit_lists for h in hits[:50]])
                for h in all_hits:
                    score=0
                    for rh,hits in hit_lists:
                        if any(abs(x-h)<max(64,len(s)//2) for x in hits[:50]): score+=1
                    if score>=2: best.append((score,h))
                best=sorted(set(best),reverse=True)[:3]
                print(f"   -> {os.path.basename(p6111)}: runs {len(hit_lists)}/{len(runs)} found; best candidates {best}")
                for score,h in best[:2]:
                    lo=max(0,h-64); hi=h+max(80,len(s)//2)
                    print(f"      @{h}: {data1[lo:hi].hex().upper()}")
