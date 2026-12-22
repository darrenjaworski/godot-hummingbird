"""Generate one image from assets/PROMPTS.md with a Nous-hosted model via Hermes.

Each run is billed to the Nous account Hermes is logged in to. See AGENTS.md for setup.
Usage: generate_image.py NAME {square|landscape|portrait} [REFERENCE_IMAGE ...]
"""
import json
import pathlib
import re
import sys
import urllib.request

HERMES = pathlib.Path.home() / ".hermes/hermes-agent"
ASSETS = pathlib.Path(__file__).resolve().parent.parent / "assets"
MODEL = "openai/gpt-image-2.6/sunburst/text-to-image"

if len(sys.argv) < 3:
    sys.exit(__doc__)
name, aspect, *refs = sys.argv[1:]
refs = [str(pathlib.Path(ref).resolve()) for ref in refs]
out = ASSETS / "raw" / f"{name}.png"
if out.exists():  # checked first, so a clash never costs an image
    sys.exit(f"{out} exists; use a new name such as {name}_v2")
match = re.search(rf"^## {re.escape(name)}\.png.*?\n\n(.*?)(?=\n\n## |\Z)",
                  (ASSETS / "PROMPTS.md").read_text(), re.S | re.M)
if not match:
    sys.exit(f"No '## {name}.png' section in PROMPTS.md")
prompt = match.group(1).strip()

sys.path.insert(0, str(HERMES))
from tools import image_generation_tool as hermes  # noqa: E402

# Changes this process only, never the Hermes config.
model = hermes.FAL_MODELS[MODEL]
if "transparent background" in prompt:
    model["defaults"]["background"] = "transparent"
model["sizes"] = {**model["sizes"], "landscape": {"width": 1536, "height": 800}}  # arena shape

options = {"reference_image_urls": refs} if refs else {}
result = json.loads(hermes.image_generate_tool(prompt, aspect, fal_model=MODEL, **options))
if not result.get("success"):
    sys.exit(f"Failed: {result.get('error')}")
print("source:", result["image"])
if result["image"].startswith("http"):
    out.write_bytes(urllib.request.urlopen(result["image"], timeout=60).read())
else:
    out.write_bytes(pathlib.Path(result["image"]).read_bytes())
print("saved:", out)
