"""Tkinter front end. Heavy work runs on a worker thread; the UI only polls a queue."""
from __future__ import annotations

import os
import queue
import threading
import traceback
from pathlib import Path
from tkinter import (BooleanVar, Canvas, DoubleVar, END, StringVar, Text, Tk, filedialog, messagebox, ttk)

import numpy as np
from PIL import Image, ImageTk

from . import dem as D
from . import osm, pipeline as P, raster, render
from .grid import make_grid
from .net import Cancelled
from .vectors import VectorOptions, build_layers

FEATURE_LABELS = [
    ("roads", "Roads"), ("trails", "Hiking trails"), ("railways", "Railways"), ("waterways", "Rivers & streams"),
    ("waterbodies", "Lakes, ponds, wetlands"), ("forest", "Forests"), ("grassland", "Grasslands"),
    ("meadow", "Meadows"), ("scrubland", "Scrubland"), ("agriculture", "Farmland"), ("developed", "Developed land"),
    ("buildings", "Buildings"), ("parking", "Parking areas"),
]
LAYER_TOGGLES = [("hillshade", "Terrain hillshade"), ("roads", "Roads"), ("trails", "Trails"), ("railways", "Railways"),
                 ("waterways", "Rivers"), ("waterbodies", "Waterbodies"), ("forest", "Forests"),
                 ("grassland", "Grasslands"), ("meadow", "Meadows"), ("scrubland", "Scrub"),
                 ("agriculture", "Farmland"), ("developed", "Developed"), ("buildings", "Buildings"),
                 ("boundary", "Map boundary")]


class App:
    def __init__(self, root: Tk):
        self.root = root
        root.title("Last Haul GeoWorld")
        root.geometry("1280x800")
        self.q: "queue.Queue" = queue.Queue()
        self.job: P.Job | None = None
        self.info = None
        self.pgrid = None            # preview grid: full source extent at real-world scale
        self.phs = None              # preview hillshade RGB
        self.pelev = None
        self.layers = None
        self.acq = None
        self.crop_work = None
        self.view = None             # (x0, z0, x1, z1) local rect shown
        self.photo = None
        self.drag = None
        self.sources: list[str] = []
        self.v = {k: BooleanVar(value=True) for k, _ in FEATURE_LABELS}
        self.show = {k: BooleanVar(value=True) for k, _ in LAYER_TOGGLES}
        self.name = StringVar(value="my_map")
        self.out = StringVar(value=str(P.TOOL_ROOT / "generated_maps"))
        self.width = StringVar(value="2000")
        self.length = StringVar(value="")
        self.res = StringVar(value="2048")
        self.vscale = StringVar(value="1.0")
        self.vfollow = BooleanVar(value=False)
        self.smooth = StringVar(value="0")
        self.feather = StringVar(value="0")
        self.keep_aspect = BooleanVar(value=True)
        self.overpass = BooleanVar(value=False)
        self.offline = BooleanVar(value=False)
        self.osm_file = StringVar(value="")
        self.crop_mode = BooleanVar(value=False)
        self._build()
        self.root.after(100, self._poll)

    # ------------------------------------------------------------------ layout
    def _build(self):
        left = ttk.Frame(self.root, padding=6)
        left.pack(side="left", fill="y")
        right = ttk.Frame(self.root, padding=4)
        right.pack(side="left", fill="both", expand=True)

        nb = ttk.Notebook(left)
        nb.pack(fill="x")
        s = ttk.Frame(nb, padding=6)
        t = ttk.Frame(nb, padding=6)
        f = ttk.Frame(nb, padding=6)
        nb.add(s, text="1 Source")
        nb.add(t, text="2 Terrain")
        nb.add(f, text="3 Features")

        ttk.Button(s, text="Select elevation files...", command=self.pick_files).pack(fill="x")
        self.src_box = Text(s, width=48, height=7, wrap="word", state="disabled")
        self.src_box.pack(fill="x", pady=4)
        ttk.Label(s, text="Package name").pack(anchor="w")
        ttk.Entry(s, textvariable=self.name).pack(fill="x")
        ttk.Label(s, text="Output folder").pack(anchor="w")
        r = ttk.Frame(s)
        r.pack(fill="x")
        ttk.Entry(r, textvariable=self.out).pack(side="left", fill="x", expand=True)
        ttk.Button(r, text="...", width=3, command=self.pick_out).pack(side="left")

        def row(parent, label, var, hint=""):
            fr = ttk.Frame(parent)
            fr.pack(fill="x", pady=2)
            ttk.Label(fr, text=label, width=24).pack(side="left")
            ttk.Entry(fr, textvariable=var, width=10).pack(side="left")
            if hint:
                ttk.Label(fr, text=hint, foreground="#666").pack(side="left", padx=4)

        ttk.Checkbutton(t, text="Select crop area by dragging on the preview", variable=self.crop_mode).pack(anchor="w")
        ttk.Button(t, text="Use whole elevation area", command=self.clear_crop).pack(fill="x", pady=2)
        self.crop_lbl = ttk.Label(t, text="Area: whole source")
        self.crop_lbl.pack(anchor="w", pady=2)
        row(t, "Playable width (m)", self.width)
        row(t, "Playable length (m)", self.length, "blank = keep aspect")
        ttk.Checkbutton(t, text="Preserve aspect ratio", variable=self.keep_aspect).pack(anchor="w")
        fr = ttk.Frame(t)
        fr.pack(fill="x", pady=2)
        ttk.Label(fr, text="Heightmap resolution", width=24).pack(side="left")
        ttk.Combobox(fr, textvariable=self.res, width=9, values=["1024", "2048", "4096", "8192"]).pack(side="left")
        row(t, "Vertical scale", self.vscale)
        ttk.Checkbutton(t, text="Vertical scale follows horizontal compression", variable=self.vfollow).pack(anchor="w")
        row(t, "Smoothing (real m)", self.smooth)
        row(t, "Mask feathering (m)", self.feather)

        for k, label in FEATURE_LABELS:
            ttk.Checkbutton(f, text=label, variable=self.v[k]).pack(anchor="w")
        ttk.Separator(f).pack(fill="x", pady=4)
        ttk.Checkbutton(f, text="Allow Overpass fallback", variable=self.overpass).pack(anchor="w")
        ttk.Checkbutton(f, text="Offline (cache and downloaded regions only)", variable=self.offline).pack(anchor="w")
        ttk.Label(f, text="Or import OSM file (.pbf/.osm/.json):").pack(anchor="w")
        fr = ttk.Frame(f)
        fr.pack(fill="x")
        ttk.Entry(fr, textvariable=self.osm_file).pack(side="left", fill="x", expand=True)
        ttk.Button(fr, text="...", width=3, command=self.pick_osm).pack(side="left")
        ttk.Button(f, text="Fetch features for preview", command=self.fetch_features).pack(fill="x", pady=6)

        box = ttk.LabelFrame(left, text="Preview layers", padding=4)
        box.pack(fill="x", pady=4)
        for i, (k, label) in enumerate(LAYER_TOGGLES):
            ttk.Checkbutton(box, text=label, variable=self.show[k], command=self.redraw).grid(
                row=i // 2, column=i % 2, sticky="w")

        gen = ttk.LabelFrame(left, text="Generate", padding=4)
        gen.pack(fill="x")
        b = ttk.Frame(gen)
        b.pack(fill="x")
        self.gen_btn = ttk.Button(b, text="Generate", command=self.generate)
        self.gen_btn.pack(side="left", fill="x", expand=True)
        self.cancel_btn = ttk.Button(b, text="Cancel", command=self.cancel, state="disabled")
        self.cancel_btn.pack(side="left")
        ttk.Button(b, text="Open folder", command=self.open_folder).pack(side="left")
        self.stage = ttk.Label(gen, text="Idle")
        self.stage.pack(anchor="w")
        self.bar = ttk.Progressbar(gen, maximum=1000)
        self.bar.pack(fill="x")
        self.log = Text(gen, width=48, height=8, wrap="word", state="disabled")
        self.log.pack(fill="both", expand=True, pady=2)

        self.canvas = Canvas(right, bg="#181820", highlightthickness=0)
        self.canvas.pack(fill="both", expand=True)
        self.status = ttk.Label(right, text="Select elevation files to begin.")
        self.status.pack(anchor="w")
        c = self.canvas
        c.bind("<ButtonPress-1>", self._down)
        c.bind("<B1-Motion>", self._move)
        c.bind("<ButtonRelease-1>", self._up)
        c.bind("<ButtonPress-2>", self._down_pan)
        c.bind("<B2-Motion>", self._move_pan)
        c.bind("<ButtonPress-3>", self._down_pan)
        c.bind("<B3-Motion>", self._move_pan)
        c.bind("<MouseWheel>", self._wheel)
        c.bind("<Configure>", lambda e: self.redraw())

    # ------------------------------------------------------------------ helpers
    def _log(self, line: str):
        self.q.put(("log", line))

    def _post(self, kind, *a):
        self.q.put((kind, *a))

    def _poll(self):
        try:
            while True:
                k, *a = self.q.get_nowait()
                if k == "log":
                    self.log.config(state="normal")
                    self.log.insert(END, a[0] + "\n")
                    self.log.see(END)
                    self.log.config(state="disabled")
                elif k == "progress":
                    self.bar["value"] = a[0] * 1000
                    self.stage.config(text=f"{a[1]}: {a[2]}" if a[2] else a[1])
                elif k == "preview_ready":
                    self.redraw(reset=True)
                elif k == "redraw":
                    self.redraw()
                elif k == "status":
                    self.status.config(text=a[0])
                elif k == "done":
                    self._finished(*a)
                elif k == "error":
                    self._busy(False)
                    messagebox.showerror("Problem", a[0])
        except queue.Empty:
            pass
        self.root.after(100, self._poll)

    def _busy(self, busy: bool):
        self.gen_btn.config(state="disabled" if busy else "normal")
        self.cancel_btn.config(state="normal" if busy else "disabled")

    def _run(self, fn, *args):
        """Run fn(job) in a thread with progress/log wired in."""
        self.job = P.Job(progress=lambda f, st, m: self._post("progress", f, st, m), log=self._log)
        self._busy(True)

        def work():
            try:
                fn(self.job, *args)
            except Cancelled:
                self._post("done", None, "Cancelled.")
            except D.NeedsGeoreference as e:
                self._post("error", f"{e}\nhas no geographic metadata.")
            except Exception as e:
                self._log(traceback.format_exc())
                self._post("error", f"{e}")
        threading.Thread(target=work, daemon=True).start()

    def cancel(self):
        if self.job:
            self.job.cancel_event.set()
            self._log("Cancelling...")

    # ------------------------------------------------------------------ source
    def pick_files(self):
        fs = filedialog.askopenfilenames(title="Elevation files",
                                         filetypes=[("Elevation rasters", "*.tif *.tiff *.hgt *.img *.asc *.png *.raw *.r16"),
                                                    ("All files", "*.*")])
        if not fs:
            return
        fs = list(fs)
        try:
            fs = [self._georef_if_needed(f) for f in fs]
        except Exception as e:
            messagebox.showerror("Heightmap", str(e))
            return
        self.sources = fs
        self.crop_work = None
        self._run(self._load_sources)

    def _georef_if_needed(self, f: str) -> str:
        if Path(f).suffix.lower() not in (".png", ".raw", ".r16", ".r32"):
            return f
        from tkinter import simpledialog
        b = simpledialog.askstring("Geographic bounds needed",
                                   f"{Path(f).name} has no geographic metadata.\nEnter bounds as min_lon,min_lat,max_lon,max_lat:")
        e = simpledialog.askstring("Elevation range", "Metres for black and white: low,high")
        o = simpledialog.askstring("Orientation", "north-up or south-up (top row is north/south):", initialvalue="north-up")
        if not (b and e and o):
            raise ValueError("Bounds, elevation range and orientation are required for plain heightmaps.")
        bounds = tuple(float(x) for x in b.split(","))
        rng = tuple(float(x) for x in e.split(","))
        size = None
        if Path(f).suffix.lower() != ".png":
            sz = simpledialog.askstring("RAW size", "Pixel size width,height (16-bit unsigned):")
            size = tuple(int(x) for x in sz.split(","))
        return str(D.georeference_heightmap(f, bounds, rng, P.TOOL_ROOT / "cache" / "georef", o, size))

    def _load_sources(self, job: P.Job):
        job.progress(0.0, "Reading files", "Source")
        info = P.inspect_sources(self.sources)
        self.info = info
        lines = [f"Region: lon {info['bounds_lonlat'][0]:.4f}..{info['bounds_lonlat'][2]:.4f}, "
                 f"lat {info['bounds_lonlat'][1]:.4f}..{info['bounds_lonlat'][3]:.4f}",
                 f"CRS used: {info['work_crs_name']}",
                 f"Size: {info['extent_m'][0] / 1000:.2f} x {info['extent_m'][1] / 1000:.2f} km, finest cell "
                 f"{info['finest_resolution_m']:.2f} m",
                 f"Elevation: {info['elevation_min']:.0f} to {info['elevation_max']:.0f} m (estimate)"]
        for f in info["files"]:
            lines.append(f"- {f['name']}: {f['width']}x{f['height']}, {f['orientation']}, "
                         f"{f['valid_fraction_estimate'] * 100:.0f}% valid")
        if not info["tiles_overlap_or_touch"]:
            lines.append("! Some tiles do not touch; gaps will be filled from the nearest data.")
        self.root.after(0, lambda: self._set_text(self.src_box, "\n".join(lines)))
        job.progress(0.3, "Building terrain preview (first time is slow)", "Source")
        a, (w, h) = P.terrain_preview(self.sources, info, 1400, P.TOOL_ROOT / "cache")
        a, _ = D.fill_nodata(a)
        self.pelev = a
        ext = info["extent_work_crs"]
        self.pgrid = make_grid(info["work_crs"], ext, ext[2] - ext[0], ext[3] - ext[1], px=(w, h))
        hs = raster.hillshade(a, self.pgrid.mpp_x, self.pgrid.mpp_z, zexag=1.5)
        self.phs = render.hillshade_rgb(hs, a)
        self.layers = None
        self.acq = None
        self.view = None
        job.progress(1.0, "Ready", "Source")
        self._post("preview_ready")
        self._post("done", None, "Terrain preview ready. Drag on the preview to crop (tick the crop box).")

    def _set_text(self, w, txt):
        w.config(state="normal")
        w.delete("1.0", END)
        w.insert("1.0", txt)
        w.config(state="disabled")

    def pick_out(self):
        d = filedialog.askdirectory()
        if d:
            self.out.set(d)

    def pick_osm(self):
        f = filedialog.askopenfilename(filetypes=[("OSM data", "*.pbf *.osm *.json"), ("All", "*.*")])
        if f:
            self.osm_file.set(f)

    # ------------------------------------------------------------------ preview
    def redraw(self, reset=False):
        if self.pgrid is None or self.phs is None:
            return
        cw, ch = max(self.canvas.winfo_width(), 50), max(self.canvas.winfo_height(), 50)
        xmin, zmin, xmax, zmax = self.pgrid.local_bounds()
        if reset or self.view is None:
            self.view = (xmin, zmin, xmax, zmax)
        x0, z0, x1, z1 = self.view
        # keep the aspect of the view equal to the canvas
        vw, vh = x1 - x0, z1 - z0
        sc = min(cw / vw, ch / vh)
        x1 = x0 + cw / sc
        z1 = z0 + ch / sc
        self.view = (x0, z0, x1, z1)
        self.sc = sc
        show = {k: v.get() for k, v in self.show.items()}
        img = render.render_view(self.pgrid, self.phs, self.layers, show, self.view, (cw, ch))
        if self.crop_work:
            from PIL import ImageDraw
            d = ImageDraw.Draw(img)
            a = self.pgrid.proj_to_local(self.crop_work[0], self.crop_work[3])
            b = self.pgrid.proj_to_local(self.crop_work[2], self.crop_work[1])
            d.rectangle([(a[0] - x0) * sc, (a[1] - z0) * sc, (b[0] - x0) * sc, (b[1] - z0) * sc],
                        outline=(255, 255, 0), width=3)
        self.photo = ImageTk.PhotoImage(img)
        self.canvas.delete("all")
        self.canvas.create_image(0, 0, image=self.photo, anchor="nw")

    def _to_local(self, ex, ey):
        x0, z0, _, _ = self.view
        return x0 + ex / self.sc, z0 + ey / self.sc

    def _down(self, e):
        if self.crop_mode.get():
            self.drag = ("crop", e.x, e.y)
        else:
            self._down_pan(e)

    def _move(self, e):
        if self.drag and self.drag[0] == "crop":
            self.redraw()
            self.canvas.create_rectangle(self.drag[1], self.drag[2], e.x, e.y, outline="yellow", width=2)
        else:
            self._move_pan(e)

    def _up(self, e):
        if self.drag and self.drag[0] == "crop":
            a = self._to_local(self.drag[1], self.drag[2])
            b = self._to_local(e.x, e.y)
            self.drag = None
            if abs(a[0] - b[0]) * 1.0 < 20 or abs(a[1] - b[1]) < 20:
                return
            x0, x1 = sorted((a[0], b[0]))
            z0, z1 = sorted((a[1], b[1]))
            xmin, zmin, xmax, zmax = self.pgrid.local_bounds()
            x0, x1, z0, z1 = max(x0, xmin), min(x1, xmax), max(z0, zmin), min(z1, zmax)
            E0, N1 = self.pgrid.local_to_proj(x0, z0)
            E1, N0 = self.pgrid.local_to_proj(x1, z1)
            self.crop_work = (float(E0), float(N0), float(E1), float(N1))
            self.layers = None
            self.acq = None
            self._crop_label()
            self.redraw()
        self.drag = None

    def _crop_label(self):
        if self.crop_work:
            w, h = self.crop_work[2] - self.crop_work[0], self.crop_work[3] - self.crop_work[1]
            self.crop_lbl.config(text=f"Area: {w / 1000:.2f} x {h / 1000:.2f} km (cropped)")
            if not self.width.get():
                self.width.set(str(int(w)))
        else:
            self.crop_lbl.config(text="Area: whole source")

    def clear_crop(self):
        self.crop_work = None
        self.layers = None
        self._crop_label()
        self.redraw()

    def _down_pan(self, e):
        self.drag = ("pan", e.x, e.y, self.view)

    def _move_pan(self, e):
        if self.drag and self.drag[0] == "pan":
            _, sx, sy, v = self.drag
            dx, dz = (e.x - sx) / self.sc, (e.y - sy) / self.sc
            self.view = (v[0] - dx, v[1] - dz, v[2] - dx, v[3] - dz)
            self.redraw()

    def _wheel(self, e):
        if self.view is None:
            return
        f = 0.8 if e.delta > 0 else 1.25
        px, pz = self._to_local(e.x, e.y)
        x0, z0, x1, z1 = self.view
        self.view = (px - (px - x0) * f, pz - (pz - z0) * f, px + (x1 - px) * f, pz + (z1 - pz) * f)
        self.redraw()

    # ------------------------------------------------------------------ settings / run
    def _settings(self) -> P.Settings:
        def num(v, d=None):
            v = v.get().strip()
            return float(v) if v else d
        res = self.res.get().strip().lower()
        px = None
        resolution = 2048
        if "x" in res:
            px = tuple(int(x) for x in res.split("x"))
        else:
            resolution = int(res)
        return P.Settings(
            name=self.name.get().strip() or "map", sources=list(self.sources), out_root=Path(self.out.get()),
            crop_work=self.crop_work, map_width_m=num(self.width), map_length_m=num(self.length),
            preserve_aspect=self.keep_aspect.get(), resolution=resolution, px=px,
            vertical_scale=num(self.vscale, 1.0), vertical_follows_horizontal=self.vfollow.get(),
            smooth_m=num(self.smooth, 0.0) or 0.0, feather_m=num(self.feather, 0.0) or 0.0,
            features=[k for k, _ in FEATURE_LABELS if self.v[k].get()], allow_overpass=self.overpass.get(),
            offline=self.offline.get(), manual_osm=self.osm_file.get().strip() or None)

    def fetch_features(self):
        if self.info is None:
            messagebox.showinfo("Features", "Select elevation files first.")
            return
        try:
            s = self._settings()
        except ValueError as e:
            messagebox.showerror("Settings", f"Check the numbers you typed: {e}")
            return
        self._run(self._fetch, s)

    def _fetch(self, job: P.Job, s: P.Settings):
        job.progress(0.0, "Finding the selected area", "Geographic data")
        ext = P.resolve_extent(self.info, s)
        # features are placed on the preview grid (real-world scale) for display
        g = self.pgrid
        from pyproj import Transformer
        grid_sel = make_grid(self.info["work_crs"], ext, resolution=256)
        ac = osm.Acquirer(osm.AcquireSettings(Path(s.cache_dir), tuple(s.provider_order), s.allow_overpass, s.timeout,
                                              s.retries, Path(s.manual_osm) if s.manual_osm else None, s.offline),
                          job.log, job.stage_progress(0.0, 0.9), job.check)
        acq = ac.acquire(grid_sel.lonlat_bounds(), sorted(s.features))
        self.acq = acq
        hf = D.Heightfield(g, self.pelev, float(self.pelev.min()), 1.0)
        self.layers = build_layers(acq.features, g, hf, set(s.features), VectorOptions(), cancel=job.check)
        job.log("Found: " + ", ".join(f"{k}={v}" for k, v in self.layers.counts.items() if v))
        self._post("redraw")
        self._post("done", None, "Features loaded. Toggle layers on the left.")

    def generate(self):
        if not self.sources:
            messagebox.showinfo("Generate", "Select elevation files first.")
            return
        try:
            s = self._settings()
        except ValueError as e:
            messagebox.showerror("Settings", f"Check the numbers you typed: {e}")
            return

        def work(job, s):
            r = P.generate(s, job, acquisition=self.acq if self.acq and not s.manual_osm else None)
            self._post("done", r, "")
        self._run(work, s)

    def _finished(self, r, msg):
        self._busy(False)
        if r is not None:
            if r["passed"]:
                messagebox.showinfo("Finished", f"Validated package written to\n{r['out_dir']}")
            else:
                errs = "\n".join(f"- {c['name']}: {c['detail']}" for c in r["validation"]["errors"])
                messagebox.showerror("Validation FAILED", f"Alignment could not be verified. Do not use this package.\n\n{errs}")
            self.stage.config(text="Done" if r["passed"] else "Validation FAILED")
        elif msg:
            self.stage.config(text=msg)

    def open_folder(self):
        d = Path(self.out.get()) / (self.name.get().strip() or "map")
        d = d if d.exists() else Path(self.out.get())
        d.mkdir(parents=True, exist_ok=True)
        os.startfile(str(d))


def run_gui() -> int:
    root = Tk()
    App(root)
    root.mainloop()
    return 0
