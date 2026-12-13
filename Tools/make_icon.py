#!/usr/bin/env python3
"""Generate opaque iOS icon assets using only Python's standard library."""
import json
import math
import struct
import zlib
from pathlib import Path

root = Path(__file__).resolve().parents[1] / "App" / "Assets.xcassets"
out = root / "AppIcon.appiconset"
out.mkdir(parents=True, exist_ok=True)
(root / "Contents.json").write_text(json.dumps({"info":{"author":"xcode","version":1}},indent=2)+"\n")
def chunk(kind, data):
    return struct.pack(">I",len(data))+kind+data+struct.pack(">I",zlib.crc32(kind+data)&0xffffffff)

def make(size):
    raw=bytearray()
    for y in range(size):
        raw.append(0)
        v=(y+.5)/size-.5
        for x in range(size):
            u=(x+.5)/size-.5
            r=math.hypot(u,v)
            glow=math.exp(-r*r*23)
            rgb=[8+8*glow,17+42*glow,35+53*glow]
            def blend(color, alpha):
                a=max(0,min(1,alpha))
                for i in range(3):
                    rgb[i]=rgb[i]*(1-a)+color[i]*a
            for radius,strength in ((.24,.50),(.32,.32),(.39,.18)):
                blend((78,224,240),strength*math.exp(-((r-radius)/.0035)**2))
            blend((80,240,239),.85*math.exp(-r*r*170))
            # Four-point mark and two orbital points.
            diamond=abs(u)/.095+abs(v)/.16
            blend((238,255,255),.95*math.exp(-((diamond-1)/.035)**2))
            for a,rad in ((-.68,.32),(2.50,.24)):
                d=math.hypot(u-rad*math.cos(a),v-rad*math.sin(a))
                blend((186,250,255),max(0,min(1,(.014-d)*size+0.5)))
            raw.extend(max(0,min(255,int(c))) for c in rgb)
    data=b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",size,size,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b"")
    filename=f"icon-{size}.png"
    (out/filename).write_bytes(data)
    return filename

entries=[]
slots=[("iphone",20,[2,3]),("iphone",29,[2,3]),("iphone",40,[2,3]),("iphone",60,[2,3]),
       ("ipad",20,[1,2]),("ipad",29,[1,2]),("ipad",40,[1,2]),("ipad",76,[1,2]),("ipad",83.5,[2]),
       ("ios-marketing",1024,[1])]
generated={}
for idiom,points,scales in slots:
    for scale in scales:
        pixels=int(points*scale)
        if pixels not in generated:
            generated[pixels]=make(pixels)
        entries.append({"idiom":idiom,"size":f"{points}x{points}","scale":f"{scale}x","filename":generated[pixels]})
(out/"Contents.json").write_text(json.dumps({"images":entries,"info":{"author":"xcode","version":1}},indent=2)+"\n")
print("Zhiwei icon assets generated:",len(generated),"PNG sizes")
