"""Create a self-contained local index beside the external Godot captures."""
import argparse
import csv
import json
from pathlib import Path

DOC = Path("Documentation/AssetProduction/Equipment/Attachments")
PAGE = """<!doctype html>
<html lang="en"><meta charset="utf-8"><title>Last Haul | Assembly review</title>
<style>
body{color:#e5e8e3;background:#161b1c;font:16px system-ui;margin:2rem auto;padding:0 2rem;max-width:1280px}
h1{font-size:1.3rem;font-weight:500} small,code,output{color:#d8b779} nav{display:flex;flex-wrap:wrap;gap:.6rem}
button,input,select{padding:.6em .9em;background:#2d3637;color:#fff;border:1px solid #62706e;border-radius:3px}
button{cursor:pointer} input{flex:1} img{width:100%;display:block} [hidden]{display:none}
code{display:block;overflow-wrap:anywhere;margin:1rem 0} figure{margin:1.3rem 0} figcaption{margin:.5em 0;color:#aebdbb}
</style>
<h1>LAST HAUL &nbsp; / &nbsp; Assembly review</h1>
<nav><input id="query" aria-label="Filter builds" placeholder="Search weapon, part, finish or capture">
<select id="status" aria-label="Decision"><option value="">All decisions</option><option>BLOCKED</option><option>PASS</option><option>FAIL</option></select>
<label><input type="checkbox" id="changes"> With earlier capture</label>
<button id="prev">← Previous</button><button id="next">Next →</button></nav>
<p><output id="count"></output></p>
<main><b id="title"></b><code id="build"></code>
<figure><figcaption id="now"></figcaption><img id="picture" alt="Current fitted build with two opposing details"></figure>
<figure id="history"><figcaption id="prior"></figcaption><img id="previous" alt="Previous matched capture"></figure>
<small>The visual decision applies to this capture. Check the actual contact in both close views.</small></main>
<script>
const source=DATASET, el=id=>document.getElementById(id);
let cursor=0, results=[];
function show(delta=0){
  cursor=results.length ? (cursor+delta+results.length)%results.length : 0;
  el('count').textContent=results.length ? (cursor+1)+' / '+results.length+' matching builds' : 'No matching builds';
  document.querySelector('main').hidden=!results.length;
  if(!results.length) return;
  const [host,part,slot,finish,face,stop,build,state,image,older]=results[cursor];
  el('title').textContent=[host,part,slot,finish||'default',face,stop].join('   /   ');
  el('build').textContent=build;
  el('now').textContent=state+'    ·    '+image;
  el('picture').src=image;
  el('history').hidden=!older;
  if(older){el('prior').textContent='Earlier    ·    '+older;el('previous').src=older;}
}
function filter(){
  const terms=el('query').value.trim().toLowerCase().split(/ +/), state=el('status').value;
  results=source.filter(r=>(!state||r[7]===state)&&(!el('changes').checked||r[9])&&terms.every(t=>r.join(' ').toLowerCase().includes(t)));
  cursor=0;show();
}
for(const id of ['query','status','changes']) el(id).oninput=filter;
el('prev').onclick=()=>show(-1);el('next').onclick=()=>show(1);
document.onkeydown=e=>{if(['INPUT','SELECT'].includes(e.target.tagName))return;
  if(e.key==='ArrowRight')show(1);if(e.key==='ArrowLeft')show(-1);};
filter();
</script></html>"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--ledger", type=Path, default=DOC / "fit.csv")
    args = parser.parse_args()
    root = args.root.resolve()
    fields = ("weapon", "part", "slot", "finish", "face", "stop", "build", "visual", "evidence", "before")
    with args.ledger.open(encoding="utf-8-sig", newline="") as stream:
        data = [[r[k] for k in fields] for r in csv.DictReader(stream)]
    for row in data:
        for image in filter(None, row[-2:]):
            path = root / image
            if path.suffix != ".jpg" or not path.is_file() or not path.resolve().is_relative_to(root):
                raise ValueError(image)
    html = PAGE.replace("DATASET", json.dumps(data, separators=(",", ":")).replace("<", r"\u003c"))
    (root / "review.html").write_text(html, encoding="utf-8")
    print(len(data), "assemblies indexed", root / "review.html")


if __name__ == "__main__":
    main()
