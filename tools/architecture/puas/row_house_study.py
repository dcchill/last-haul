"""Non-issuing section schedules for all row-house briefs. GIS required."""
from argparse import ArgumentParser
from collections import Counter
import json

from . import allocation, row_house as house, site_frame
from .plan import require, digest
from .streets_check import file_hash

OUTPUT=allocation.DOCS/"row"/"sections.json"


def screening():
    source=site_frame.SiteFrames()
    keys=[k for k,b in source._briefs.items() if b["family"]=="row_house"]
    require(len(keys)==16,"check proposed row-house workload")
    rows=[]
    for key in keys:
        f=source.resolve(key,upper_rise=3.49)
        s=house.section(f)
        s.update(frame_sha256=digest(f),width_m=f["width"],street=f["site"]["frontage"]["street"],
                 edge=f["site"]["edge"],survey_sha256=f["survey_sha256"],origin=f["origin"],yaw=f["yaw"])
        rows.append(s)
    return dict(schema="puas-row-sections/1",usage="Survey review only. No game properties or routes.",
                boundary=source.boundary,licensing=source.licensing,
                proposal_sha256=file_hash(allocation.OUTPUT),screening_sha256=file_hash(site_frame.STUDY),
                access=dict(Counter(r["access"] for r in rows)),sections=rows)


if __name__=="__main__":
    cli=ArgumentParser(description=__doc__)
    cli.add_argument("--write",action="store_true")
    args=cli.parse_args()
    report=screening()
    if args.write:
        OUTPUT.write_text(json.dumps(report,ensure_ascii=False,indent=2,allow_nan=False)+"\n")
    require(json.loads(OUTPUT.read_text())==report,"stale section study")
    print(report["access"])
