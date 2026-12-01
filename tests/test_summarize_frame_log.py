"""Check frame summaries with synthetic logs from both frame-line formats."""

import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "scripts" / "summarize-frame-log.py"


class FrameLogSummary(unittest.TestCase):
    def test_counts_slow_frames_and_pipelines_in_both_formats(self):
        formats = {
            "legacy": "without a host pipeline ({building} being made)",
            "current": "draws or dispatches ({building} being made) and 1 indirect",
        }
        for name, dropped in formats.items():
            with self.subTest(format=name), tempfile.TemporaryDirectory() as tmp:
                log = Path(tmp, "victory.log")
                log.write_text(
                    "".join(
                        f"2026-01-01T12:00:{second:02d}.100000Z INFO victory_gpu::host: "
                        "4.0 fps, 250.0 ms/frame (80.0 preparing: copies 6.0 ms 1.0 MB, "
                        "textures 10.0 ms 2.0 MB), 1500 draws/frame, dropped 2 "
                        f"{dropped.format(building=building)}\n"
                        for second, building in ((0, 0), (5, 3))
                    ),
                    encoding="utf-8",
                )
                run = subprocess.run(
                    [sys.executable, "-I", str(SCRIPT), str(log)],
                    text=True, capture_output=True, check=True,
                )
                report = json.loads(run.stdout)
                self.assertEqual(report["samples"], 2)
                self.assertEqual(report["median_frame_ms"], 250.0)
                self.assertEqual(report["slow_samples"], 2)
                self.assertEqual(report["slow_samples_with_zero_pipelines_building"], 1)


if __name__ == "__main__":
    unittest.main()
