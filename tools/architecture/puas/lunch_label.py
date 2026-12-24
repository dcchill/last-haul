"""Print just the Juniper Lunch masthead. The Cove print atlas stays unchanged."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont


def print_label():
    root = Path(__file__).resolve().parents[3]
    face = Image.new("RGB",(432,208),"#244c47")
    ink = ImageDraw.Draw(face)
    small = ImageFont.truetype(str(root/"assets/ui/type/ibmplexmono/IBMPlexMono-Medium.ttf"),27)
    large = ImageFont.truetype("LiberationSerif-BoldItalic.ttf",65)
    ink.text((216,54),"E A S T   M A I N",fill="#eab460",anchor="mm",font=small)
    ink.line((48,92,384,92),fill="#eab460",width=2)
    ink.text((216,145),"Juniper Lunch",fill="#f1dfba",anchor="mm",font=large)
    face.save(root/"assets/puas/downtown/juniper_cover.png")


if __name__=="__main__":
    print_label()
