"""Adds equal width digits to Readex Pro, so times line up in columns.

Readex Pro draws each digit as wide as its own shape (the Arabic zero is less
than half as wide as the three) and has no "tnum" feature. An app that asks for
tabular figures, as this one does for every clock, is silently ignored.

This adds that feature: a second copy of each digit, Western and Arabic, centred
in a cell of one width at every weight. Ordinary text keeps the first copy.

Run it once on a fresh download of the font (needs fonttools):

    python3 tool/add_even_digits.py assets/fonts/readex_pro/ReadexPro-Variable.ttf

test/widget/real_font_digits_test.dart fails if the font lacks these digits.
"""

import copy
import sys

from fontTools.otlLib.builder import buildSingleSubstSubtable
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables import otTables
from fontTools.varLib.iup import iup_delta

# Each set's cell, in the font's units (1000 to the letter height): a little
# wider than its widest digit when bold.
SETS = (("0123456789", 620), ("٠١٢٣٤٥٦٧٨٩", 590))
NO_VARIATION = 0xFFFFFFFF


def add_even_digit(font: TTFont, name: str, cell: int) -> str:
    """Copies the digit [name], centred in a cell [cell] wide."""
    even = f"{name}.tnum"
    glyf, metrics = font["glyf"], font["hmtx"].metrics
    original = glyf[name]
    if original.isComposite():
        raise ValueError(f"{name} is built from other glyphs")
    advance = metrics[name][0]
    points = original.coordinates

    glyph = copy.deepcopy(original)
    glyph.coordinates.translate((round((cell - advance) / 2), 0))
    glyf[even] = glyph
    glyph.recalcBounds(glyf)
    metrics[even] = (cell, glyph.xMin)

    # As the weight changes, the shape grows about its middle and the cell
    # stays the same. The last four points are the glyph's own margins.
    outline = [*points, (0, 0), (advance, 0), (0, 0), (0, 0)]
    ends = original.endPtsOfContours
    variations = []
    for variation in font["gvar"].variations[name]:
        variation = copy.deepcopy(variation)
        deltas = iup_delta(variation.coordinates, outline, ends)
        middle = (deltas[-4][0] + deltas[-3][0]) / 2
        variation.coordinates = [
            (round(x - middle), round(y)) for x, y in deltas[:-4]
        ] + [(0, 0)] * 4
        variations.append(variation)
    font["gvar"].variations[even] = variations
    font["HVAR"].table.AdvWidthMap.mapping[even] = NO_VARIATION

    classes = font["GDEF"].table.GlyphClassDef.classDefs
    if name in classes:
        classes[even] = classes[name]
    return even


def add_tnum(font: TTFont, pairs: dict[str, str]) -> None:
    """Adds the "tnum" feature, swapping each digit for its even copy."""
    gsub = font["GSUB"].table
    lookup = otTables.Lookup()
    lookup.LookupType, lookup.LookupFlag = 1, 0
    lookup.SubTable = [buildSingleSubstSubtable(pairs)]
    lookup.SubTableCount = 1
    gsub.LookupList.Lookup.append(lookup)
    gsub.LookupList.LookupCount = len(gsub.LookupList.Lookup)

    record = otTables.FeatureRecord()
    record.FeatureTag = "tnum"
    record.Feature = otTables.Feature()
    record.Feature.FeatureParams = None
    record.Feature.LookupListIndex = [gsub.LookupList.LookupCount - 1]
    record.Feature.LookupCount = 1
    # Features are kept in order of their names, so the others move along.
    old = gsub.FeatureList.FeatureRecord
    new = sorted([*old, record], key=lambda each: each.FeatureTag)
    place = {id(each): index for index, each in enumerate(new)}
    for script in gsub.ScriptList.ScriptRecord:
        languages = [each.LangSys for each in script.Script.LangSysRecord]
        for language in filter(None, [script.Script.DefaultLangSys, *languages]):
            moved = [place[id(old[index])] for index in language.FeatureIndex]
            language.FeatureIndex = sorted([*moved, place[id(record)]])
            language.FeatureCount = len(language.FeatureIndex)
            if language.ReqFeatureIndex != 0xFFFF:
                language.ReqFeatureIndex = place[id(old[language.ReqFeatureIndex])]
    gsub.FeatureList.FeatureRecord = new
    gsub.FeatureList.FeatureCount = len(new)


def main(path: str) -> None:
    font = TTFont(path)
    font.ensureDecompiled()  # read it all before its list of glyphs grows
    features = font["GSUB"].table.FeatureList.FeatureRecord
    if any(each.FeatureTag == "tnum" for each in features):
        sys.exit(f"{path} already has equal width digits")
    characters = font.getBestCmap()
    pairs = {
        characters[ord(digit)]: add_even_digit(font, characters[ord(digit)], cell)
        for digits, cell in SETS
        for digit in digits
    }
    font.setGlyphOrder(list(font["glyf"].glyphOrder))
    add_tnum(font, pairs)
    font.save(path)
    print(f"Added {len(pairs)} equal width digits to {path}")


if __name__ == "__main__":
    main(sys.argv[1])
