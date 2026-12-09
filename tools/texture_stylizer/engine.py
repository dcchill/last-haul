"""Explicit, in-memory texture channel operations; no files are written."""

from dataclasses import dataclass
import math

import numpy as np
from PIL import Image, ImageFilter

ENGINE_VERSION = 3
CHANNELS = ("albedo", "normal", "roughness", "metallic", "ao", "orm", "passthrough")


def validate_image(image):
    """Reject inputs whose color/data meaning cannot be preserved."""
    if image.format not in {None, "PNG", "JPEG", "WEBP"}:
        raise ValueError("supported formats are PNG, JPEG and WebP")
    if image.info.get("icc_profile") or image.mode not in {"RGB", "RGBA", "L", "LA", "P"}:
        raise ValueError("unsupported color profile or image mode")
    if getattr(image, "n_frames", 1) != 1:
        raise ValueError("animated images are not supported")
    if image.getexif().get(274, 1) != 1:
        raise ValueError("apply EXIF orientation before processing")
    if image.width * image.height > 16_777_216:
        raise ValueError("image exceeds the 16 megapixel processing limit")


@dataclass(frozen=True)
class Profile:
    detail_reduction: float = 0.15
    color_simplification: float = 0.33
    normal_strength: float = 0.6
    roughness_simplification: float = 0.5
    default_resolution: int = 256

    def __post_init__(self):
        for name in ("detail_reduction", "color_simplification", "normal_strength", "roughness_simplification"):
            value = getattr(self, name)
            if isinstance(value, bool) or not isinstance(value, (int, float)) or not math.isfinite(value) or not 0 <= value <= 1:
                raise ValueError(f"{name} must be between 0 and 1")
        if type(self.default_resolution) is not int or self.default_resolution < 1:
            raise ValueError("default_resolution must be a positive integer")


def _size(image, limit):
    scale = min(1, limit / max(image.size))
    return tuple(max(1, round(n * scale)) for n in image.size)


def process(image, channel, profile=Profile(), flip_normal_y=False):
    """Return a new image. Channel must be explicitly supplied by the caller."""
    if channel not in CHANNELS:
        raise ValueError(f"unsupported channel: {channel}")
    if flip_normal_y and channel != "normal":
        raise ValueError("flip_normal_y requires the normal channel")
    validate_image(image)
    if channel == "normal" and image.mode not in {"RGB", "RGBA"}:
        raise ValueError("normal maps must contain RGB vector components")
    rgba = image.convert("RGBA")
    size = _size(rgba, profile.default_resolution)
    if channel == "normal":
        vectors = np.asarray(rgba, dtype=np.float32)[..., :3] / 127.5 - 1
        vectors[..., :2] *= profile.normal_strength
        if flip_normal_y:
            vectors[..., 1] *= -1
        # Average components before normalizing, rather than filtering encoded normals as colors.
        vectors = np.stack([np.asarray(Image.fromarray(vectors[..., i], mode="F").resize(size, Image.Resampling.BOX)) for i in range(3)], axis=-1)
        lengths = np.linalg.norm(vectors, axis=-1, keepdims=True)
        vectors = np.divide(vectors, lengths, out=np.zeros_like(vectors), where=lengths > 1e-8)
        vectors[..., 2] = np.where(lengths[..., 0] > 1e-8, vectors[..., 2], 1)
        rgb = Image.fromarray(np.uint8(np.clip(np.rint((vectors + 1) * 127.5), 0, 255)), "RGB")
    elif channel in {"metallic", "passthrough"}:
        rgb = rgba.convert("RGB").resize(size, Image.Resampling.NEAREST)
    elif channel == "orm":
        r, g, b = rgba.convert("RGB").split()
        # Keep discrete metallic classes and independently process the linear data channels.
        r = r.resize(size, Image.Resampling.BOX)
        g = _roughness(g, size, profile.roughness_simplification)
        b = b.resize(size, Image.Resampling.NEAREST)
        rgb = Image.merge("RGB", (r, g, b))
    elif channel == "roughness":
        rgb = Image.merge("RGB", tuple(_roughness(c, size, profile.roughness_simplification) for c in rgba.convert("RGB").split()))
    else:
        rgb = rgba.convert("RGB").resize(size, Image.Resampling.NEAREST if channel == "albedo" else Image.Resampling.BOX)
        if channel == "albedo":
            # Smooth low-contrast noise, preserving labels and cutout boundaries.
            if profile.detail_reduction and rgba.getchannel("A").getextrema() == (255, 255):
                filtered = rgb.filter(ImageFilter.MedianFilter(3))
                difference = np.abs(np.asarray(rgb, dtype=np.int16) - np.asarray(filtered, dtype=np.int16))
                mask = Image.fromarray(np.uint8(np.max(difference, axis=-1) <= 32) * 255)
                rgb = Image.composite(Image.blend(rgb, filtered, profile.detail_reduction), rgb, mask)
            levels = max(8, round(256 - 224 * profile.color_simplification))
            data = np.asarray(rgb, dtype=np.float32)
            quantized = np.rint(data * (levels - 1) / 255) * 255 / (levels - 1)
            rgb = Image.fromarray(np.uint8(np.clip(quantized, 0, 255)), "RGB")
    alpha = rgba.getchannel("A").resize(size, Image.Resampling.NEAREST)
    rgb.putalpha(alpha)
    return rgb


def _roughness(channel, size, strength):
    channel = channel.resize(size, Image.Resampling.BOX)
    return Image.blend(channel, channel.filter(ImageFilter.MedianFilter(3)), strength)
