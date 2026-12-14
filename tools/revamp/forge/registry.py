"""Family modules under assets/ register props with @prop. make.py finds the module by the literal
`@prop("<kind>"`, or by a `# props: a b c` comment for kinds registered in a loop."""

REG = {}


def prop(kind, *more, size=0, radius=0.002, ao=0.15, density=380, limit=2048, micro="hard", views=None, floor=True, group="props",
         samples=32, desc="", nudge=(0, 0, 0), **args):
    """Register a builder `fn(a, **args)`. `more` names further kinds built by the same function,
    which can tell them apart by a.name. `nudge` shifts the whole prop on to its recorded centre."""
    def deco(fn):
        for k in (kind, *more):
            REG[k] = dict(fn=fn, size=size, radius=radius, ao=ao, density=density, limit=limit, micro=micro, views=views or {},
                          floor=floor, group=group, samples=samples, nudge=nudge, desc=desc or (fn.__doc__ or "").strip().split("\n")[0], args=args)
        return fn
    return deco
