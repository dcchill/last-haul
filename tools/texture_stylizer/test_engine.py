import unittest

import numpy as np
from PIL import Image

from engine import Profile, process


class EngineTests(unittest.TestCase):
    def test_normal_strength_and_normalization(self):
        image = Image.new("RGB", (4, 4), (204, 128, 230))
        out = np.asarray(process(image, "normal"))[0, 0, :3] / 127.5 - 1
        self.assertAlmostEqual(float(np.linalg.norm(out)), 1, delta=0.01)
        self.assertAlmostEqual(float(out[0] / out[2]), 0.6 * 76.5 / 102.5, delta=0.02)

    def test_orm_metal_and_alpha_are_not_blended(self):
        a = np.zeros((4, 4, 4), dtype=np.uint8)
        a[..., 0], a[..., 1], a[..., 3] = 110, 170, 255
        a[:, 2:, 2] = 255
        a[:, :2, 3] = 0
        out = np.asarray(process(Image.fromarray(a), "orm", Profile(default_resolution=2)))
        self.assertEqual(set(out[..., 2].flat), {0, 255})
        self.assertEqual(set(out[..., 3].flat), {0, 255})
        self.assertTrue(np.all(out[..., 0] == 110))

    def test_dimensions_and_no_upscale(self):
        image = Image.new("RGBA", (100, 50), (30, 50, 70, 123))
        self.assertEqual(process(image, "albedo", Profile(default_resolution=40)).size, (40, 20))
        self.assertEqual(process(image, "albedo").size, image.size)
        self.assertEqual(process(image, "albedo").getpixel((0, 0))[3], 123)

    def test_unknown_channels_rejected(self):
        with self.assertRaises(ValueError):
            process(Image.new("RGB", (1, 1)), "unknown")

    def test_invalid_profiles(self):
        for value in (float("nan"), float("inf"), -0.1, 1.1, True, "0.5", None):
            with self.subTest(value=value), self.assertRaises(ValueError):
                Profile(detail_reduction=value)
        for value in (True, 0, -1, 2.5):
            with self.subTest(resolution=value), self.assertRaises(ValueError):
                Profile(default_resolution=value)

    def test_albedo_retains_high_contrast_edges(self):
        pixels = np.zeros((8, 8, 3), dtype=np.uint8)
        pixels[:, 3] = 255
        out = np.asarray(process(Image.fromarray(pixels), "albedo", Profile(detail_reduction=1)))
        np.testing.assert_array_equal(out[..., :3], pixels)

    def test_cutout_hidden_colors_do_not_bleed(self):
        pixels = np.zeros((8, 8, 4), dtype=np.uint8)
        pixels[..., 0] = 255
        pixels[:, 4:] = (0, 255, 0, 255)
        out = np.asarray(process(Image.fromarray(pixels), "albedo", Profile(default_resolution=4, detail_reduction=1)))
        self.assertTrue(np.all(out[:, 2:, 0] == 0))
        self.assertTrue(np.all(out[:, 2:, 1] == 255))
        self.assertTrue(np.all(out[:, :2, 3] == 0))

    def test_normal_flip_and_source_unchanged(self):
        image = Image.new("RGB", (4, 4), (160, 200, 230))
        before = image.tobytes()
        positive = np.asarray(process(image, "normal"))[0, 0, 1]
        negative = np.asarray(process(image, "normal", flip_normal_y=True))[0, 0, 1]
        self.assertAlmostEqual(int(positive) + int(negative), 255, delta=1)
        self.assertEqual(image.tobytes(), before)
        with self.assertRaises(ValueError):
            process(image, "albedo", flip_normal_y=True)
        with self.assertRaises(ValueError):
            process(image.convert("L"), "normal")

    def test_passthrough_is_exact_at_original_size(self):
        image = Image.fromarray(np.arange(64, dtype=np.uint8).reshape(4, 4, 4))
        np.testing.assert_array_equal(np.asarray(process(image, "passthrough")), np.asarray(image))

    def test_albedo_noise_reduction_can_be_disabled(self):
        pixels = np.random.default_rng(7).integers(0, 256, (8, 8, 3), dtype=np.uint8)
        profile = Profile(default_resolution=4, color_simplification=0, detail_reduction=0)
        expected = Image.fromarray(pixels).resize((4, 4), Image.Resampling.NEAREST)
        actual = process(Image.fromarray(pixels), "albedo", profile)
        np.testing.assert_array_equal(np.asarray(actual)[..., :3], np.asarray(expected))

    def test_default_noise_reduction_is_subtle(self):
        image = Image.new("RGB", (5, 5), (128, 128, 128))
        image.putpixel((2, 2), (148, 148, 148))
        before = image.tobytes()
        result = process(image, "albedo", Profile(color_simplification=0))
        self.assertEqual(result.getpixel((2, 2)), (145, 145, 145, 255))
        self.assertEqual(result.getpixel((0, 0)), (128, 128, 128, 255))
        self.assertEqual(image.tobytes(), before)

    def test_animation_orientation_and_large_images_rejected(self):
        import io
        frames = [Image.new("RGB", (2, 2), color) for color in ("red", "blue")]
        data = io.BytesIO()
        frames[0].save(data, format="PNG", save_all=True, append_images=frames[1:])
        data.seek(0)
        with Image.open(data) as image, self.assertRaisesRegex(ValueError, "animated"):
            process(image, "albedo")
        image = Image.new("RGB", (1, 1))
        image.getexif()[274] = 6
        with self.assertRaisesRegex(ValueError, "orientation"):
            process(image, "albedo")
        image.getexif()[274] = 1
        from unittest.mock import patch
        with patch.object(image, "_size", (8192, 8192)), self.assertRaisesRegex(ValueError, "megapixel"):
            process(image, "albedo")


if __name__ == "__main__":
    unittest.main()
