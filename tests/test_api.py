import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from meteora.api import (format_time, letter_for, normalize_item, parse_lyrics,
                         preferred_container, stats_for)


class ApiTest(unittest.TestCase):
    def test_format_time(self):
        self.assertEqual(format_time(30), "0:30")
        self.assertEqual(format_time(3661), "1:01:01")

    def test_letter(self):
        self.assertEqual(letter_for("Águas"), "A")
        self.assertEqual(letter_for("+44"), "#")

    def test_container(self):
        self.assertEqual(preferred_container("mov,mp4,m4a,3gp,3g2,mj2"), "m4a")

    def test_quality(self):
        raw = {"RunTimeTicks": 301 * 10_000_000, "MediaSources": [{"Container": "flac", "MediaStreams": [
            {"Type": "Audio", "Codec": "flac", "BitRate": 989000, "SampleRate": 44100,
             "BitDepth": 16, "Channels": 2}]}]}
        item = normalize_item({"Id": "abc", "Name": "Song", "Type": "Audio", **raw})
        self.assertEqual(item["stats"]["headline"], "FLAC · 44.1 kHz")
        self.assertIn("16-bit", item["stats"]["detail"])
        self.assertEqual(item["duration"], 301)
        self.assertEqual(item["artistLine"], None)

    def test_lyrics(self):
        doc = parse_lyrics({"Lyrics": [
            {"Text": "second", "Start": 20_000_000},
            {"Text": "first", "Start": 10_000_000},
            {"Text": "  "},
        ]})
        self.assertTrue(doc["synced"])
        self.assertEqual([x["text"] for x in doc["lines"]], ["first", "second"])
        self.assertEqual(doc["lines"][0]["time"], 1.0)


if __name__ == "__main__":
    unittest.main()
