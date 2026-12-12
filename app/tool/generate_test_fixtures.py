"""Generates realistic fixture artwork for the sample PDF reports."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
FIXTURES = ROOT / "test" / "fixtures"
FIXTURES.mkdir(parents=True, exist_ok=True)
FONT_DIR = ROOT / "assets" / "fonts"


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONT_DIR / name), size)


def receipt() -> None:
    width, height = 760, 1180
    image = Image.new("RGB", (width, height), (255, 253, 247))
    draw = ImageDraw.Draw(image)
    ink = (26, 32, 44)
    muted = (112, 122, 136)
    line = (218, 222, 228)

    draw.rectangle((0, 0, width, 8), fill=(38, 136, 245))
    draw.text((54, 54), "BLUE ORCHID", font=font("InterDisplay-Bold.ttf", 46), fill=ink)
    draw.text((54, 112), "H O T E L   ·   P U N E", font=font("Inter-SemiBold.ttf", 16), fill=muted)
    draw.text((54, 162), "Plot 14, Koregaon Park, Pune 411001", font=font("Inter-Regular.ttf", 17), fill=muted)
    draw.text((54, 186), "GSTIN 27AABCB1429P1ZQ  ·  +91 20 4100 8820", font=font("Inter-Regular.ttf", 15), fill=muted)

    draw.text((54, 250), "TAX INVOICE", font=font("Inter-Bold.ttf", 20), fill=ink)
    draw.text((520, 252), "No. BO-4412", font=font("Inter-Medium.ttf", 17), fill=muted)
    draw.text((520, 278), "03 Dec 2026  ·  14:30", font=font("Inter-Regular.ttf", 15), fill=muted)
    draw.line((54, 320, width - 54, 320), fill=line, width=2)

    draw.text((54, 348), "GUEST", font=font("Inter-SemiBold.ttf", 13), fill=muted)
    draw.text((54, 372), "A. Sharma  ·  Northstar Industrial", font=font("Inter-Medium.ttf", 18), fill=ink)
    draw.text((54, 400), "Room 402  ·  1 night  ·  Deluxe king", font=font("Inter-Regular.ttf", 16), fill=muted)

    rows = [
        ("Room charge — 1 night", "800.00"),
        ("Breakfast buffet", "150.00"),
        ("Service charge", "50.00"),
    ]
    y = 470
    draw.text((54, y), "DESCRIPTION", font=font("Inter-SemiBold.ttf", 13), fill=muted)
    draw.text((560, y), "AMOUNT", font=font("Inter-SemiBold.ttf", 13), fill=muted)
    y += 28
    draw.line((54, y, width - 54, y), fill=line, width=1)
    for label, amount in rows:
        y += 22
        draw.text((54, y), label, font=font("Inter-Regular.ttf", 18), fill=ink)
        draw.text((560, y), f"INR {amount}", font=font("Inter-Medium.ttf", 18), fill=ink)
        y += 30
        draw.line((54, y, width - 54, y), fill=(238, 240, 244), width=1)

    y += 26
    draw.text((54, y), "Subtotal", font=font("Inter-Regular.ttf", 17), fill=muted)
    draw.text((560, y), "INR 1,000.00", font=font("Inter-Medium.ttf", 17), fill=ink)
    y += 30
    draw.text((54, y), "CGST 6% + SGST 6%", font=font("Inter-Regular.ttf", 17), fill=muted)
    draw.text((560, y), "INCLUDED", font=font("Inter-Medium.ttf", 17), fill=ink)
    y += 42
    draw.rectangle((54, y, width - 54, y + 84), fill=(235, 245, 255))
    draw.text((78, y + 20), "TOTAL PAID", font=font("Inter-Bold.ttf", 19), fill=(23, 102, 194))
    draw.text((500, y + 14), "₹1,000.00", font=font("InterDisplay-Bold.ttf", 34), fill=(23, 102, 194))
    y += 122

    draw.text((54, y), "PAID BY  ·  VISA CARD ending 4417", font=font("Inter-SemiBold.ttf", 15), fill=muted)
    y += 40
    draw.line((54, y, width - 54, y), fill=line, width=2)
    y += 26
    draw.text((54, y), "Thank you for staying with us.", font=font("Inter-Medium.ttf", 18), fill=ink)
    draw.text((54, y + 30), "This is a computer-generated invoice.", font=font("Inter-Regular.ttf", 14), fill=muted)

    # Add a little paper texture so the appendix image reads as a photo/scan.
    overlay = Image.new("RGB", image.size, (255, 255, 255))
    noise = Image.effect_noise((width, height), 18).convert("L")
    image = Image.composite(overlay, image, noise.point(lambda value: 26 if value > 148 else 0))
    image.save(FIXTURES / "receipt-blue-orchid.png")


def logo() -> None:
    size = 640
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle((8, 8, size - 8, size - 8), radius=132, fill=(11, 32, 57, 255))
    draw.ellipse((96, 96, size - 96, size - 96), fill=(38, 136, 245, 255))
    # Simple compass-star mark.
    cx = cy = size / 2
    for angle, color in (((0, -1), (255, 255, 255, 255)), ((0, 1), (204, 230, 255, 255))):
        points = [
            (cx, cy - 190),
            (cx + 66, cy + 10),
            (cx, cy + 60),
            (cx - 66, cy + 10),
        ]
        if angle == (0, 1):
            points = [(2 * cx - x, 2 * cy - y) for x, y in points]
        draw.polygon(points, fill=color)
    draw.ellipse((cx - 20, cy - 20, cx + 20, cy + 20), fill=(11, 32, 57, 255))
    image.save(FIXTURES / "company-logo.png")


def irctc_ticket() -> None:
    width, height = 760, 1020
    image = Image.new("RGB", (width, height), (250, 252, 255))
    draw = ImageDraw.Draw(image)
    ink = (20, 30, 48)
    muted = (100, 115, 134)
    line = (212, 224, 238)

    draw.rectangle((0, 0, width, 10), fill=(23, 102, 194))
    draw.text((54, 48), "IRCTC E-TICKET", font=font("InterDisplay-Bold.ttf", 40), fill=ink)
    draw.text((54, 104), "INDIAN RAILWAYS  ·  ELECTRONIC RESERVATION SLIP", font=font("Inter-SemiBold.ttf", 15), fill=muted)
    draw.line((54, 148, width - 54, 148), fill=line, width=2)

    draw.text((54, 174), "PNR NO.", font=font("Inter-SemiBold.ttf", 14), fill=muted)
    draw.text((54, 198), "PNR-7841203", font=font("InterDisplay-Bold.ttf", 28), fill=(23, 102, 194))
    draw.text((430, 174), "JOURNEY DATE", font=font("Inter-SemiBold.ttf", 14), fill=muted)
    draw.text((430, 200), "04 Dec 2026 · 09:10", font=font("Inter-Medium.ttf", 22), fill=ink)

    draw.rectangle((54, 268, width - 54, 402), fill=(235, 244, 255), outline=line, width=2)
    draw.text((80, 290), "FROM: PUNE JN (PUNE)", font=font("Inter-Bold.ttf", 22), fill=ink)
    draw.text((80, 326), "TO: MUMBAI CSMT (CSMT)", font=font("Inter-Bold.ttf", 22), fill=ink)
    draw.text((80, 362), "Train 12124 · Deccan Queen Express · Chair Car (CC)", font=font("Inter-Regular.ttf", 16), fill=muted)

    y = 446
    for label, val in [
        ("Passenger", "A. Sharma (EMP-1042)"),
        ("Ticket Fare (incl. GST)", "INR 3,120.00"),
        ("IRCTC Convenience Fee", "INR 80.00"),
        ("Payment Mode", "UPI AutoPay"),
    ]:
        draw.text((54, y), label, font=font("Inter-Regular.ttf", 19), fill=muted)
        draw.text((470, y), val, font=font("Inter-Medium.ttf", 19), fill=ink)
        y += 42
        draw.line((54, y - 10, width - 54, y - 10), fill=line, width=1)

    y += 28
    draw.rectangle((54, y, width - 54, y + 88), fill=(232, 248, 242))
    draw.text((80, y + 24), "TOTAL FARE PAID", font=font("Inter-Bold.ttf", 20), fill=(17, 138, 104))
    draw.text((495, y + 18), "₹3,200.00", font=font("InterDisplay-Bold.ttf", 34), fill=(17, 138, 104))
    image.save(FIXTURES / "receipt-irctc.png")


if __name__ == "__main__":
    receipt()
    logo()
    irctc_ticket()
    print("Wrote fixtures to", FIXTURES)
