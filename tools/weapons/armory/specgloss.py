"""Convert the original SLR specular/glossiness sheets in linear space.

The legacy filenames are retained as the GLB texture interface. Packed red
stores Godot's scalar dielectric specular parameter, green roughness and blue
the approximate metallic fraction. These original SLR files have no authored AO.
The glTF metallic/roughness binding already reads only green and blue.

See Khronos KHR_materials_pbrSpecularGlossiness and Godot's F0 function in
scene_forward_lights_inc.glsl. A scalar dielectric reflectance is an approximation
for chromatic specular pixels. Keep the original source archive for review.
"""

import argparse
import io
import json
import zipfile
from pathlib import Path

import numpy as np
from PIL import Image

SLR_ACTIVE_SHEETS = frozenset(("Upper_Receiver", "Lower_Receiver", "Hand_Guard", "Magazine", "Pistol_Grip",
                              "ButtStock", "Barrel", "Bolt", "Buffer", "Charging_Handle", "Dust_Cover",
                              "Iron_Sight", "Lower_2", "Magpul", "Metal", "Picatinny_Rail"))


def linear(values):
    return np.where(values <= 0.04045, values / 12.92, ((values + 0.055) / 1.055) ** 2.4)


def srgb(values):
    values = np.clip(values, 0.0, 1.0)
    return np.where(values <= 0.0031308, values * 12.92, 1.055 * values ** (1 / 2.4) - 0.055)


def brightness(values):
    return np.sqrt(np.sum(values ** 2 * np.array([0.299, 0.587, 0.114], dtype=np.float32), axis=2))


def convert(diffuse, specular, glossiness):
    if diffuse.size != specular.size or diffuse.size != glossiness.size:
        raise ValueError("Specular/glossiness inputs must share their UV atlas dimensions")
    diffuse = linear(np.asarray(diffuse.convert("RGB"), dtype=np.float32) / 255.0)
    specular = linear(np.asarray(specular.convert("RGB"), dtype=np.float32) / 255.0)
    roughness = 1.0 - np.asarray(glossiness.convert("L"), dtype=np.float32) / 255.0
    dielectric = 0.04
    strength = specular.max(axis=2)
    diffuse_brightness = brightness(diffuse)
    specular_brightness = brightness(specular)
    # Solve the metallic fraction against the diffuse and specular response.
    # Below F0=.04, retain the original lower dielectric reflectance directly.
    b = diffuse_brightness * (1.0 - strength) / (1.0 - dielectric) + specular_brightness - 2.0 * dielectric
    c = dielectric - specular_brightness
    metal = np.clip((-b + np.sqrt(np.maximum(b * b - 4.0 * dielectric * c, 0.0))) / (2.0 * dielectric), 0.0, 1.0)
    metal = np.where(specular_brightness < dielectric, 0.0, metal)
    fraction = metal[..., None]
    base_diffuse = diffuse * ((1.0 - strength) / (1.0 - dielectric) / np.maximum(1.0 - metal, 1e-6))[..., None]
    base_specular = (specular - dielectric * (1.0 - fraction)) / np.maximum(fraction, 1e-6)
    color = np.clip(base_diffuse * (1.0 - fraction ** 2) + base_specular * fraction ** 2, 0.0, 1.0)
    color = np.where(fraction == 0.0, diffuse, color)
    # The remaining dielectric contribution follows Godot's F0=.16*specular².
    residual = (specular_brightness - metal * brightness(color)) / np.maximum(1.0 - metal, 1e-6)
    specular_amount = np.sqrt(np.clip(residual / 0.16, 0.0, 1.0))
    specular_amount = np.where(metal > 0.99999, 0.5, specular_amount)
    reconstructed = color * fraction + (0.16 * specular_amount ** 2)[..., None] * (1.0 - fraction)

    def image(values):
        return Image.fromarray(np.round(np.clip(values, 0.0, 1.0) * 255).astype(np.uint8))

    return image(srgb(color)), image(np.stack((specular_amount, roughness, metal), axis=2)), {
        "mean_f0_error": float(np.abs(reconstructed - specular).mean()),
        "mean_metallic": float(metal.mean()),
        "mean_roughness": float(roughness.mean()),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("sheets", nargs="+", help="Source prefixes, e.g. Upper_Receiver Magazine")
    args = parser.parse_args()
    if args.output.resolve().is_relative_to(Path(__file__).resolve().parents[3]):
        raise ValueError("Convert to a disposable directory before visual acceptance")
    args.output.mkdir(parents=True, exist_ok=True)
    manifest = {}
    with zipfile.ZipFile(args.archive) as archive:
        for name in args.sheets:
            # The final Silencer entries match the installed baseline. Store
            # each selected archive member CRC so duplicate names are traceable.
            inputs = [archive.getinfo(f"textures/{name}_{suffix}.png") for suffix in ("Diffuse", "Specular", "Glossiness")]
            originals = [Image.open(io.BytesIO(archive.read(member))) for member in inputs]
            color, response, metrics = convert(*originals)
            for image, suffix in ((color, "paint"), (response, "orm")):
                image.save(args.output / f"{name.lower()}_{suffix}.jpg", quality=98, subsampling=0, optimize=False)
            manifest[name] = {"members": {member.filename: f"{member.CRC:08x}" for member in inputs}, **metrics}
            print(name, metrics)
    (args.output / "source-conversion.json").write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()
