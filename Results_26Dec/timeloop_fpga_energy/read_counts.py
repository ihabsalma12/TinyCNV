import re,os
import os; P=os.path.join(os.path.dirname(os.path.abspath(__file__)),"access_counts","")
def acc(path):
    s=open(P+path+"/timeloop-mapper.stats.txt").read(); out={}
    macs=int(re.search(r"Computes \(total\) +: (\d+)",s)[1]); cyc=int(re.search(r"\nCycles: (\d+)",s)[1])
    for lv in re.split(r"\nLevel \d+\n-+\n",s)[1:]:
        n=re.search(r"=== (\S+) ===",lv)[1]
        if n not in("RF","GLB","DRAM"): continue
        for t,b in re.findall(r"^    (Weights|Inputs|Outputs):\n((?:        .*\n)+)",lv,re.M):
            g=lambda k,d=0.:(lambda m:float(m[1]) if m else d)(re.search(k+r" +: ([\d.]+)",b)); inst=g(r"Utilized instances \(max\)",1.)
            out[n,t]=dict(rd=g(r"Scalar reads \(per-instance\)")*inst,up=g(r"Scalar updates \(per-instance\)")*inst,fi=g(r"Scalar fills \(per-instance\)")*inst,E=g(r"Energy \(total\)"))
    return macs,cyc,out
if __name__=="__main__":
    for r in ["timeloop_reconfig/out/conv1","timeloop_reconfig/out/conv2","timeloop_reconfig/out/conv3","timeloop_reconfig_fck4/out/fc1_256","timeloop_reconfig_fck4/out/fc2_40"]+[f"timeloop/out/{l}_{d}_8x8" for l in("conv2","conv3") for d in("WS","OS")]:
        m,c,a=acc(r); print("\n",r,"macs",m,"cycles",c)
        for k,v in a.items(): print("  ",k,{x:round(y) for x,y in v.items()},"per MAC",round((v["rd"]+v["up"]+v["fi"])/m,5))
