"""Self-check for bat_read.read_capped and BatPuter v4 marketplace invariants.
Run: python3 test_bat_read.py
"""
import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

from bat_read import read_capped

ROOT = Path(__file__).resolve().parent


def test_bat_read():
    d = tempfile.mkdtemp()
    try:
        good = os.path.join(d, "state.json")
        with open(good, "wb") as f:
            f.write(b'{"a":1}')

        assert read_capped(good, 1024) == b'{"a":1}'          # regular file, under cap
        assert read_capped(good, 3) == b""                     # over cap -> rejected
        assert read_capped(os.path.join(d, "missing"), 1024) == b""

        link = os.path.join(d, "link.json")
        os.symlink(good, link)
        assert read_capped(link, 1024) == b""                  # symlink -> rejected

        fifo = os.path.join(d, "fifo.json")
        os.mkfifo(fifo)
        assert read_capped(fifo, 1024) == b""                  # FIFO -> no hang, non-regular rejected
    finally:
        shutil.rmtree(d, ignore_errors=True)


def test_manifest_and_i18n():
    manifest = json.loads((ROOT / "manifest.json").read_text(encoding="utf-8"))
    assert manifest["schemaVersion"] == 1
    assert manifest["id"] == "batputer"
    assert manifest["version"] == "4.0.0"

    catalog = json.loads((ROOT / "i18n" / "en.json").read_text(encoding="utf-8"))
    assert isinstance(catalog, dict) and len(catalog) > 40
    for key, val in catalog.items():
        if isinstance(val, str):
            assert val.strip(), f"Empty i18n string for {key}"
        elif isinstance(val, dict):
            assert "one" in val and "other" in val, f"Invalid plural object for {key}"
            assert val["one"].strip() and val["other"].strip()
        else:
            raise AssertionError(f"Unexpected i18n value type for {key}: {type(val)}")


def test_qml_invariants():
    qml_files = sorted(ROOT.glob("*.qml"))
    assert len(qml_files) >= 4
    bare_color = re.compile(r"(?<!Commons\.)\bColor\.")
    bare_duration = re.compile(r"\bduration\s*:\s*\d+")
    for qml in qml_files:
        text = qml.read_text(encoding="utf-8")
        assert not bare_color.search(text), f"Bare Color.* found in {qml.name}"
        assert not bare_duration.search(text), f"Bare numeric duration found in {qml.name}"
        # Check every Text { block explicitly sets textFormat: Text.PlainText
        for m in re.finditer(r"\bText\s*\{", text):
            chunk = text[m.start():m.start() + 300]
            assert "textFormat: Text.PlainText" in chunk, f"Missing PlainText in {qml.name} near offset {m.start()}"
        # Check every TextArea { block explicitly sets textFormat: TextEdit.PlainText
        for m in re.finditer(r"\bTextArea\s*\{", text):
            chunk = text[m.start():m.start() + 300]
            assert "textFormat: TextEdit.PlainText" in chunk, f"Missing TextEdit.PlainText in {qml.name} near offset {m.start()}"


def test_storage_js_runtime():
    node = shutil.which("node")
    if not node:
        return
    src = (ROOT / "Storage.js").read_text(encoding="utf-8").replace(".pragma library", "")
    script = src + r"""
const assert = require('assert');
// Markup neutralization
const bad = '<img src="https://evil.invalid/x"><script>alert(1)</script>\x07<a href=bad';
const clean = neutralizeMarkup(bad, 200);
assert(!clean.includes('<') && !clean.includes('>') && !clean.includes('\x07'), 'Markup leaked: ' + clean);

// Config backward compatibility
const cfg = sanitizeConfig({ callSign: 'Oracle', sessionsCompleted: 4 });
assert.strictEqual(cfg.callSign, 'Oracle');
assert.strictEqual(cfg.sessionsCompleted, 4);
assert.strictEqual(cfg.checkInsEnabled, true);
assert.strictEqual(cfg.soundAlerts, true);
assert.strictEqual(cfg.showBarCountdown, true);
assert.strictEqual(cfg.pinnedMissionId, 0);

// Target-lock selection prefers pinned unresolved item, else highest priority
const agenda = [
  { id: 1, title: 'Low', priority: 'gamma', completed: false },
  { id: 2, title: 'Urgent', priority: 'omega', completed: false },
  { id: 3, title: 'Pinned', priority: 'beta', completed: false },
  { id: 4, title: 'Done', priority: 'omega', completed: true }
];
assert.strictEqual(selectActiveObjective(agenda, 0).id, 2);
assert.strictEqual(selectActiveObjective(agenda, 3).id, 3);
assert.strictEqual(selectActiveObjective(agenda, 4).id, 2);

// Alfred offline deduction engine
const rCase = queryAlfred('case: Patch Batsuit sonar', { callSign: 'Bruce', agendaList: agenda });
assert.strictEqual(rCase.action, 'addCase');
assert.strictEqual(rCase.payload, 'Patch Batsuit sonar');
const rSitrep = queryAlfred('sitrep', { callSign: 'Bruce', agendaList: agenda, sessionsCompleted: 12, streakDays: 5 });
assert(rSitrep.reply.includes('3 active') && rSitrep.reply.includes('1 resolved'));
const rNext = queryAlfred('next', { callSign: 'Bruce', agendaList: agenda, pinnedMissionId: 0 });
assert.strictEqual(rNext.action, 'pinCase');
assert.strictEqual(rNext.payload, '2');
"""
    res = subprocess.run([node, "-e", script], capture_output=True, text=True, check=False)
    assert res.returncode == 0, f"Storage.js runtime test failed:\n{res.stderr}"


def test():
    test_bat_read()
    test_manifest_and_i18n()
    test_qml_invariants()
    test_storage_js_runtime()
    print("ok")


if __name__ == "__main__":
    test()
