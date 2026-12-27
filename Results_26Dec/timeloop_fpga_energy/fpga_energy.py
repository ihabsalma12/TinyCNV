from read_counts import acc
T=3315*5e-9; uJ=lambda w:w*T*1e6; CONV=2801664
pj=lambda w,n=1:w/64/200e6*1e12/n
raw=dict(mac=uJ(.498197)/CONV*1e6, ps=uJ(.881*.9063)/(2*CONV)*1e6, ps_hi=uJ(.881)/(2*CONV)*1e6, b4=(.0010280+.0010505)/2/200e6*1e12,
 reg=uJ(.010)/3.09e6*1e6, t_rd4=pj(.080654), t_rd17=pj(.093063), t_wr17=pj(.114987), t_rw17=pj(.193534,2), t_lut17=pj(.068486,2), t_lut4=pj(.008643))
for k,v in raw.items(): print(f"{k:8s}{v:.3f}")
V=dict(mac=2.95,ps=2.4,b4=5.2,b17=8.1,w4=.7,px=.05)
def E(run,V=V,ws=False):
    m,c,a=acc(run); g=lambda l,t,*k:sum(a.get((l,t),{}).get(x,0) for x in k)/m
    rf=g("RF","Outputs","rd","up")*V["ps"]+g("RF","Weights","rd","fi")*V["w4"]+g("RF","Inputs","rd","fi")*V["px"]
    gl=(g("GLB","Weights","rd")+g("GLB","Inputs","rd"))*V["b4"]+g("GLB","Outputs","rd","up")*(V["b17"] if ws else V["b4"])
    return V["mac"],gl,rf,V["mac"]+gl+rf,m
for l in("conv2","conv3"):
    r={}
    for d in("WS","OS"):
        r[d]=E(f"timeloop/out/{l}_{d}_8x8",ws=d=="WS"); print(l,d,"MAC %.2f buffer %.2f RF %.2f total %.2f"%r[d][:4])
    print("  WS lower by %.1f%%"%(100*(1-r["WS"][3]/r["OS"][3])))
    x=8.1
    while E(f"timeloop/out/{l}_WS_8x8",dict(V,b17=x),True)[3]<r["OS"][3]: x+=.1
    print("  break-even 17-bit block RAM access %.1f pJ"%x)
    for ps in(2.36,2.68): print("  ps",ps,"OS %.2f"%E(f"timeloop/out/{l}_OS_8x8",dict(V,ps=ps))[3])
tot=0;parts=[0]*3
for n,p in [("conv1","timeloop_reconfig/out/conv1"),("conv2","timeloop_reconfig/out/conv2"),("conv3","timeloop_reconfig/out/conv3"),("fc1","timeloop_reconfig_fck4/out/fc1_256"),("fc2","timeloop_reconfig_fck4/out/fc2_40")]:
    e=E(p); u=e[3]*e[4]/1e6; tot+=u; parts=[a+b*e[4]/1e6 for a,b in zip(parts,e)]; print(n,"MAC %.2f buffer %.2f RF %.2f total %.2f pJ/MAC"%e[:4],"uJ %.2f"%u)
print("total uJ %.2f"%tot,"MAC/buffer/RF",[round(p,2) for p in parts])
print("Vivado DSP+LUTRAM+BRAM %.2f; signals+logic+clocks %.2f; static %.2f; all %.2f"%(uJ(.498+.881+.042),uJ(.793+.421+.418),uJ(.638),uJ(3.691)))
# row stationary: pixels are in LUT RAM too, and partial sums are also written into the PE from the buffer
for l in("conv2","conv3"):
    p=f"timeloop_perlayer/out/{l}_RS"; m,c,a=acc(p)
    print(l,"RS total %.2f"%(E(p,dict(V,px=.7),True)[3]+a["RF","Outputs"]["fi"]/m*V["ps"]))
# weight stationary on the same 1,024 PEs as the final design
for l,r in(("conv2","conv2_WS_2x"),("conv3","conv3_WS_1x32x32")): print(l,"32x32 WS total %.2f"%E("timeloop_reconfig_ws/out/"+r,ws=True)[3])
