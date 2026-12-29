"""Audit published checksums for benchmark.d's positive domain, not an IDK execution."""
from bisect import bisect_left
import csv, struct
from statistics import median
from pathlib import Path
here = Path(__file__).resolve().parent
def rows(name):
    with (here / name).open(newline="") as handle:
        return list(csv.DictReader(handle,delimiter="\t"))
def half(v):
    try:
        return struct.unpack(">e",struct.pack(">e",v))[0]
    except OverflowError:
        return float("inf")

# E5M3 positive codes. Include a hypothetical next value to locate overflow.
def decode(c):
    e,m=divmod(c,8)
    return (8+m)*2.0**(e-18) if e else m*2.0**(-17)
cut=[(decode(i)+decode(i+1))/2 for i in range(248)]
assert cut[-1]==63488
def quantize(v):
    k=bisect_left(cut,v)
    return k+int(k<248 and v==cut[k] and k%2==1)
def inputs(i):
    return 1+(i*37)%240
def kernel(m,c,d):
    a,b=decode(c),decode(d)
    if m==0: return c
    if m==1: return c<<7
    if m==2: return quantize(a+b)
    if m==3:
        for step in range(32):
            c=quantize(decode(c)+decode(1))
        return c
    if m==4: return quantize(half(a*b))
    if m==5: return quantize(half(a))
    raise ValueError(m)
cycles=[[kernel(m,inputs(i),inputs(i+1)) for i in range(240)] for m in range(6)]
def expected(m,n):
    # Last neighbour wraps to the first element of the full buffer.
    blocks,rest=divmod(n-1,240)
    return sum(cycles[m])*blocks+sum(cycles[m][:rest])+kernel(m,inputs(n-1),1)
raw=rows("host-benchmark.tsv")
summary=rows("host-medians.tsv")
times={}
for r in raw:
    m,n,s=[int(r[k]) for k in ("kernel","elements","sample")]
    assert expected(m,n)==int(r["logical_checksum"]),r
    key=(m,n,s,r['layout'])
    assert key not in times and int(r['nanoseconds'])>0
    times[key]=int(r['nanoseconds'])
assert len(times)==282 and len(summary)==23
groups={(m,n) for n in (256,16384,1048576,33554432) for m in range(6) if (m,n)!=(3,33554432)}
print("mode\telements\tpairs\tright_ns\tleft_ns\tleft_over_right\tleft_faster_pairs")
for r in summary:
    m,n,count=[int(r[k]) for k in ('kernel','elements','samples_per_layout')]
    groups.remove((m,n))
    assert count==(3 if n==33554432 else 7)
    right,left=([times[m,n,s,layout] for s in range(count)] for layout in ['right','left'])
    a,b=median(right),median(left)
    assert (a,b)==(int(r['right_median_ns']),int(r['left_median_ns']))
    assert f"{b/a:.6f}"==r["left_over_right"]
    print(m,n,count,a,b,r["left_over_right"],sum(y<x for x,y in zip(right,left)),sep="\t")
assert not groups
print("Verified",len(times),"checksums,",len(times)//2,"pairs,",len(summary),"median ratios.")
unchanged=[inputs(i) for i in range(240) if cycles[3][i]==inputs(i)]
print("32 increments left",len(unchanged),"of 240 input codes unchanged.")
print("Changed input codes",sorted(set(range(1,241))-set(unchanged)))
print("Products in 240-pair interior period:",cycles[4].count(0),"zero,",cycles[4].count(248),"infinite.")
