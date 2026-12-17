import contextlib
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from scripts import codex_transcript as loader


class TranscriptTest(unittest.TestCase):
    def test_streams_only_required_rows_and_keeps_title(self):
        sid = "12345678-0000-0000-0000-000000000000"
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            path = root / ("rollout-" + sid + ".jsonl")
            row = {"type": "response_item", "payload": {
                "type": "message", "role": "user", "content": "test message"}}
            path.write_text("bad json\n" + (json.dumps(row) + "\n") * 1000)
            with patch.object(loader, "CODEX_SESSIONS_DIR", root), \
                    patch.object(loader, "_load_thread_names", return_value={}), \
                    patch.object(json, "loads", wraps=json.loads) as loads, \
                    contextlib.redirect_stdout(io.StringIO()) as output:
                loader.load(sid, 500)
            self.assertIn("title: test message", output.getvalue())
            self.assertIn("[truncated:", output.getvalue())
            self.assertLess(loads.call_count, 220)
