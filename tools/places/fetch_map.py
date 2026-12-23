import pyarrow.parquet as pq, pyarrow.fs as fs, pyarrow as pa, pyarrow.compute as pc, json, os, sys, time, math, shapely
from concurrent.futures import ThreadPoolExecutor
theme,typ=sys.argv[1].split("/")
F=fs.S3FileSystem(anonymous=True,region="us-west-2",proxy_options=os.environ.get("HTTPS_PROXY"))
P={k:(v[1]-v[2]*1.15/111320/math.cos(math.radians(v[0])),v[0]-v[2]*1.15/110574,v[1]+v[2]*1.15/111320/math.cos(math.radians(v[0])),v[0]+v[2]*1.15/110574) for k,v in json.load(open("places.json")).items()}
fl=[f.path for f in F.get_file_info(fs.FileSelector(f"overturemaps-us-west-2/release/2026-12-16.0/theme={theme}/type={typ}")) if f.is_file]
drop={"sources","version","filename","bbox"}
def one(p):
    out={}
    for t in range(4):
        try:
            f=pq.ParquetFile(F.open_input_file(p,buffer_size=1<<20) if False else F.open_input_file(p)); md=f.metadata; n=md.num_columns
            ix={md.schema.column(i).path:i for i in range(n)}; X=[ix["bbox."+c] for c in("xmin","ymin","xmax","ymax")]; rg={}
            for g in range(md.num_row_groups):
                r=md.row_group(g); s=[r.column(i).statistics for i in X]
                if any(q is None or not q.has_min_max for q in s): bb=(-999,-999,999,999)
                else: bb=(s[0].min,s[1].min,s[2].max,s[3].max)
                hit=[k for k,b in P.items() if bb[0]<=b[2] and bb[2]>=b[0] and bb[1]<=b[3] and bb[3]>=b[1]]
                if hit: rg[g]=hit
            cols=[c for c in f.schema_arrow.names if c not in("sources","version")]
            for g,hit in rg.items():
                T=f.read_row_group(g,columns=cols)
                b=T["bbox"].combine_chunks()
                for k in hit:
                    q=P[k]; m=pc.and_(pc.and_(pc.less_equal(b.field("xmin"),q[2]),pc.greater_equal(b.field("xmax"),q[0])),pc.and_(pc.less_equal(b.field("ymin"),q[3]),pc.greater_equal(b.field("ymax"),q[1])))
                    s=T.filter(m)
                    if s.num_rows: out.setdefault(k,[]).extend(s.drop(["bbox"]).to_pylist())
            return out
        except Exception as e: err=e; time.sleep(1+t); out={}
    print("ERR",p[-60:],str(err)[:200]); return out
t=time.time(); res={k:[] for k in P}
with ThreadPoolExecutor(24) as ex:
    for o in ex.map(one,fl):
        for k,v in o.items(): res[k]+=v
for k,v in res.items():
    for r in v: r["geometry"]=shapely.to_geojson(shapely.from_wkb(r["geometry"]))
    json.dump(v,open(f"raw/{k}_{typ}.json","w"),default=str)
print(typ,round(time.time()-t),{k:len(v) for k,v in res.items()})
