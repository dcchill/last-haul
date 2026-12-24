"""Check Richmond infill in memory, then record only changes and pending reviews.

Run inside the private study. This never builds, installs or admits a site.
The checkpoint only partitions work. The checks run on every invocation.
"""
import argparse
from collections import Counter
from contextlib import redirect_stdout
import json
from pathlib import Path
from tempfile import NamedTemporaryFile

from . import city_batch as batch, city_sample, site_program
from .plan import ROOT, digest, require


def groups(records, size):
    """Keep each new issuer with its dependent leases, even across streets."""
    require(size > 0, "invalid batch size")
    adjacent = {key:set() for key in records}
    for key,row in records.items():
        issuer = row["brief"].get("credential",{}).get("source")
        if issuer in adjacent:
            adjacent[key].add(issuer)
            adjacent[issuer].add(key)
    result = []
    seen = set()
    for key in sorted(records):
        if key in seen:
            continue
        component = set()
        pending = [key]
        while pending:
            item = pending.pop()
            if item not in component:
                component.add(item)
                pending.extend(adjacent[item]-component)
        seen.update(component)
        require(len(component)<=size,"issuer group exceeds batch size")
        group = next((g for g in result if len(g)+len(component)<=size),None)
        if group is None:
            group = []
            result.append(group)
        group.extend(sorted(component))
    return result


def run(folder, size):
    require(ROOT.parent.name==".godot" and ROOT.name.startswith("puas-study-"),
            "use an isolated Richmond study")
    files = sorted(folder.glob("*.json"))
    base = batch.checks.installed()
    require(len(files)+len(base)==200, "supply all remaining briefs")
    work = ROOT/"temp/infill"
    work.mkdir(parents=True,exist_ok=True)
    journal = work/"progress.json"
    log = work/"checks.log"
    previous = batch.read(journal) if journal.exists() else {}
    print("Diagnostic log",log,flush=True)
    with log.open("w") as stream, redirect_stdout(stream):
        pairs = batch.preflight(files,batch.site_frame.SiteFrames())
        records = batch.select(base,[r for r,p in pairs],site_program.FAMILIES,[])
        plans = base+[p for r,p in pairs]
        batch.checks.validate_stations(plans)
        _,district = city_sample.windows(plans,city_sample.proposed())
        require(not district["findings"],str(district["findings"]))
    # Source-only edits can change the exported mesh without changing the plan.
    # Projected records have no installed program file yet.
    sources = {p.name:batch.checks.file_digest(p) for p in Path(__file__).parent.glob("*.py")}
    stamp = digest(sources)
    marks = {p["id"]:digest([r,p,stamp]) for r,p in pairs}
    changed = sorted(k for k,v in marks.items() if previous.get("plans",{}).get(k)!=v)
    batches = groups(records,size)
    summary = dict(stage="proposal checks only",installed=len(base),plans=marks,
                   projected=dict(Counter(p["access"] for p in plans)),batches=batches,
                   changed=changed, removed=sorted(set(previous.get("plans",{}))-marks.keys()))
    with NamedTemporaryFile("w",dir=work,delete=False) as dest:
        json.dump(summary,dest,indent=2)
    Path(dest.name).replace(journal)
    print(len(records),"briefs,",len(changed),"new or changed, batch sizes",list(map(len,batches)))
    print("Projected",summary["projected"],"no credit")
    print(journal)


if __name__=="__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("folder",type=Path)
    cli.add_argument("--size",type=int,default=25)
    args=cli.parse_args()
    run(args.folder,args.size)
