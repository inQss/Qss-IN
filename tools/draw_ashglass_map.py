"""Generate the out-of-game technical atlas from the same topology as Godot."""
from pathlib import Path
import re
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle

ROOT = Path(__file__).resolve().parents[1]
src = (ROOT / "scripts/ashglass_topology.gd").read_text()
vec = r"Vector3\(([-\d.]+),([-\d.]+),([-\d.]+)\)"
rooms = {}
for match in re.finditer(r'\{"id":"([^"]+)","name":"([^"]+)","center":'+vec+r',"size":Vector2\(([-\d.]+),([-\d.]+)\),"tone":(\d+)\}', src):
    id, name, x, y, z, width, depth, tone = match.groups()
    rooms[id] = dict(name=name, x=float(x), y=float(y), z=float(z), w=float(width), d=float(depth), tone=int(tone))
links = []
for m in re.finditer(r'\{"a":"([^"]+)","b":"([^"]+)","from":'+vec+r',"to":'+vec+r',"width":([-\d.]+),"gate":"([^"]*)"\}', src):
    a,b,x,y,z,X,Y,Z,w,gate=m.groups()
    links.append((a,b,tuple(map(float,(x,y,z))),tuple(map(float,(X,Y,Z))),gate))
assert len(rooms) == 10 and len(links)==12
bg="#111420"; panel="#181d2b"; ink="#dce8f4"; muted="#97a5bc"
colors={5.0:"#61c6d9",0.0:"#e3b46e",-5.0:"#b189e1"}
labels={"refuge":"Cinder\nPerch","nave":"Nave of\nBroken Light","cloister":"Forked\nCloister","crypt":"Ash\nScriptorium","cistern":"Drowned\nOrrery","well":"Dry\nWell","bell":"Bell\nCourt","aviary":"High\nRookery","overlook":"Shattered\nChoir","ridge":"Raven’s\nTraverse"}
fig,axes=plt.subplots(3,1,figsize=(10.8,10.1),gridspec_kw={"height_ratios":[21,47,20]})
fig.patch.set_facecolor(bg)
fig.subplots_adjust(left=.065,right=.985,top=.86,bottom=.07,hspace=.32)
fig.text(.065,.95,"Qss:in  /  ASHGLASS",color=ink,fontsize=23,fontweight="bold")
fig.text(.067,.913,"Topology lab · physical floor elevations, shared horizontal coordinates",color=muted,fontsize=11)
for ax,level,zlim,title in zip(axes,[5.,0.,-5.],[(-34,-13),(-34,13),(13,33)],["UPPER  +5  · EXPOSURE / BLUE LIGHT","NAVE  0  · ARRIVAL / SHORTCUTS","LOWER  −5  · ASH / VIOLET LIGHT"]):
    ax.set_facecolor(panel); ax.set_xlim(-33,33); ax.set_ylim(*zlim)
    ax.set_aspect("auto"); ax.axis("off")
    ax.set_title(title,color=colors[level],fontweight="bold",fontsize=11,loc="left",pad=10)
    for a,b,start,end,gate in links:
        if start[1]==end[1]==level:
            ax.plot([start[0],end[0]],[-start[2],-end[2]],c="#f0a36a" if gate else "#7889a1",lw=3,linestyle="--" if gate else "-",solid_capstyle="round",zorder=1)
            if gate:
                ax.text((start[0]+end[0])/2,-(start[2]+end[2])/2+1.4,"LATCH",c="#f0a36a",ha="center",fontsize=8,fontweight="bold")
        elif start[1]==level or end[1]==level:
            p,q,target=(start,end,b) if start[1]==level else (end,start,a)
            dx,dz=q[0]-p[0],q[2]-p[2]
            length=(dx**2+dz**2)**.5
            px,py=p[0],-p[2]
            step=min(4.5,length*.45)
            xx,yy=px+dx/length*step,py-dz/length*step
            if yy<zlim[0]+1 or yy>zlim[1]-1:
                yy=max(zlim[0]+1,min(zlim[1]-1,yy))
            col="#f0a36a" if gate else colors[q[1]]
            ax.annotate("",xy=(xx,yy),xytext=(px,py),arrowprops={"arrowstyle":"-|>","color":col,"lw":2,"linestyle":"--" if gate else "-"},zorder=2)
            arrow="↑" if q[1]>level else "↓"
            ha="left" if target!="well" else "right"
            bx=xx+0.65 if ha=="left" else xx-0.65
            ax.text(bx,yy,arrow+" "+{"refuge":"Refuge","nave":"Nave","cloister":"Cloister","crypt":"Scriptorium","cistern":"Orrery","well":"Dry Well","bell":"Bell Court","aviary":"Rookery","overlook":"Choir","ridge":"Traverse"}[target]+(" · latch" if gate else ""),color=col,ha=ha,va="center",fontsize=8)
    for id,r in rooms.items():
        if r["y"]!=level: continue
        x,y,w,d=r["x"],-r["z"],r["w"],r["d"]
        rect=Rectangle((x-w/2,y-d/2),w,d,facecolor=colors[level],alpha=.16,edgecolor=colors[level],linewidth=1.5,zorder=3)
        ax.add_patch(rect)
        ax.text(x,y,labels[id],color=ink,ha="center",va="center",fontsize=9.0,fontweight="semibold",zorder=4)
fig.text(.07,.035,"Solid: open passages     •     Arrows: ramps between floors     •     Amber dashed: far-side unlock",color=muted,fontsize=10)
fig.savefig(ROOT / "docs/world/ashglass-layout.png",dpi=140,facecolor=bg)
