#!/usr/bin/env python3
"""Create the iOS icon catalog from the user-approved Zhiwei artwork."""
import hashlib
import json
import subprocess
from pathlib import Path

base=Path(__file__).resolve().parents[1]
master=base/"Tools"/"zhiwei-icon.png"
expected="4586257fb251fab89de8780472f8a470f36ee65929f78284dd2e4a41686e8c13"
if not master.is_file():
    raise SystemExit("Approved Zhiwei icon missing: restore Tools/zhiwei-icon.png from Zhiwei-V1-AppIcon.zip before building.")
if hashlib.sha256(master.read_bytes()).hexdigest()!=expected:
    raise SystemExit("Approved icon checksum mismatch; refusing to substitute artwork.")
root=base/"App"/"Assets.xcassets"
out=root/"AppIcon.appiconset"
out.mkdir(parents=True,exist_ok=True)
(root/"Contents.json").write_text(json.dumps({"info":{"author":"xcode","version":1}},indent=2)+"\n")
slots=[("iphone",20,[2,3]),("iphone",29,[2,3]),("iphone",40,[2,3]),("iphone",60,[2,3]),
       ("ipad",20,[1,2]),("ipad",29,[1,2]),("ipad",40,[1,2]),("ipad",76,[1,2]),("ipad",83.5,[2]),("ios-marketing",1024,[1])]
entries=[]
generated=set()
for idiom,points,scales in slots:
    for scale in scales:
        pixels=int(points*scale)
        name=f"icon-{pixels}.png"
        if pixels not in generated:
            subprocess.run(["sips","-z",str(pixels),str(pixels),str(master),"--out",str(out/name)],check=True)
            generated.add(pixels)
        entries.append({"idiom":idiom,"size":f"{points}x{points}","scale":f"{scale}x","filename":name})
(out/"Contents.json").write_text(json.dumps({"images":entries,"info":{"author":"xcode","version":1}},indent=2)+"\n")
print("Approved Zhiwei icon catalog generated.")
