"""Build the static demo into docs/ (standard library only).

Embeds results/dashboard_data.json (plus a few numbers from results/metrics.json)
into scripts/site_template.html.
"""
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs"


def main():
    dash = json.loads((ROOT / "results/dashboard_data.json").read_text())
    metrics = json.loads((ROOT / "results/metrics.json").read_text())
    holm = {r["metric"]: r["p_holm"] for r in metrics["ab_test"]["multiple_testing"]}
    dash["metrics"] = {"funnel": metrics["funnel"], "holm_r7": holm["retention_7 (primary)"]}
    blob = json.dumps(dash, separators=(",", ":")).replace("</", "<\\/")
    html = (ROOT / "scripts/site_template.html").read_text(encoding="utf-8")
    assert "/*__DATA__*/null" in html
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir()
    (OUT / "index.html").write_text(html.replace("/*__DATA__*/null", blob), encoding="utf-8")
    (OUT / ".nojekyll").write_text("")
    print(f"wrote {OUT / 'index.html'} ({(OUT / 'index.html').stat().st_size / 1024:.0f} KB)")


if __name__ == "__main__":
    main()
