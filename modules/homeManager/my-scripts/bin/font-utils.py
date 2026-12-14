#!/usr/bin/env python3
import argparse
import copy
import dataclasses
import fractions
import io
import math
import pathlib
from typing import Self, cast

import fontTools.cffLib.specializer
import fontTools.ttLib
import fontTools.ttLib.tables
import fontTools.ttLib.tables._c_m_a_p
import fontTools.ttLib.tables._g_l_y_f


@dataclasses.dataclass
class UnicodeRange:
    start: int
    end: int
    size: int

    def __init__(self, *, start: int, end: int):
        self.start = start
        self.end = end
        self.size = self.end - self.start + 1

    def combine_range(self, that: Self) -> Self | None:
        if self.end + 1 == that.start:
            return type(self)(start=self.start, end=that.end)
        return None

    def combine_codepoint(self, codepoint: int) -> Self | None:
        if self.end + 1 == codepoint:
            return type(self)(start=self.start, end=codepoint)
        return None

    def intersect(self, that: Self) -> Self | None:
        start = max(self.start, that.start)
        end = min(self.end, that.end)
        if start > end:
            return None
        return type(self)(start=start, end=end)

    def intersect_size(self, that: Self) -> int:
        r = self.intersect(that)
        if r is None:
            return 0
        return r.size

    def union(self, that: Self) -> Self | None:
        intersection = self.intersect(that)
        if intersection is None:
            return None
        return type(self)(
            start=min(self.start, that.start), end=max(self.end, that.end)
        )


@dataclasses.dataclass
class UnicodeBlockScriptStatistics:
    script_name: str
    count: int
    total: int


@dataclasses.dataclass
class UnicodeBlock:
    block_name: str
    range: UnicodeRange
    scripts: list[UnicodeBlockScriptStatistics]

    def __init__(self, *, block_name: str, range: UnicodeRange):
        self.block_name = block_name
        self.range = range
        self.scripts = []

    def __str__(self) -> str:
        buf = io.StringIO()
        print(
            f"{self.block_name} ({self.range.start:04X}..{self.range.end:04X}) size={self.range.size}",
            file=buf,
        )
        for script in self.scripts:
            print(
                f"  {script.script_name} {script.count}/{script.total} {script.count / script.total * 100:.1f}%",
                file=buf,
            )
        return buf.getvalue()

    def size(self) -> int:
        if len(self.scripts) > 0:
            return self.scripts[0].total
        return self.range.size


@dataclasses.dataclass
class UnicodeScript:
    script_name: str
    total_size: int
    ranges: list[UnicodeRange]

    def __str__(self) -> str:
        buf = io.StringIO()
        print(f"{self.script_name}", file=buf)
        for range in self.ranges:
            print(
                f"  {range.start:04X}..{range.end:04X} {range.size}/{self.total_size} {range.size / self.total_size * 100:.1f}%",
                file=buf,
            )
        return buf.getvalue()


def parse_ucd_file(filepath: pathlib.Path):
    """
    parse_ucd_file yields lines that are not comments.
    The end of line comment is excluded.
    The newline of each line is excluded.
    """
    with open(filepath.expanduser()) as f:
        for line0 in f:
            line1 = line0.rstrip()
            hash_index = line1.find("#")
            if hash_index >= 0:
                line2 = line1[0:hash_index]
            else:
                line2 = line1
            if line2 != "":
                yield line2


def parse_blocks_txt(blocks_txt: pathlib.Path) -> list[UnicodeBlock]:
    blocks: list[UnicodeBlock] = []
    for line in parse_ucd_file(blocks_txt):
        fields = line.split(";")
        fields = [field.strip() for field in fields]
        range_syntax = fields[0]
        block_name = fields[1]
        range_syntax_fields = range_syntax.split("..")
        range_start_inclusive = int(range_syntax_fields[0], base=16)
        range_end_inclusive = int(range_syntax_fields[1], base=16)
        block = UnicodeBlock(
            block_name=block_name,
            range=UnicodeRange(start=range_start_inclusive, end=range_end_inclusive),
        )
        blocks.append(block)
    return blocks


def parse_scripts_txt(scripts_txt: pathlib.Path) -> list[tuple[UnicodeRange, str]]:
    range_and_script_pairs: list[tuple[UnicodeRange, str]] = []
    for line in parse_ucd_file(scripts_txt):
        fields = line.split(";")
        fields = [field.strip() for field in fields]
        range_syntax_or_codepoint = fields[0]
        script_name = fields[1]
        range_syntax_fields = range_syntax_or_codepoint.split("..")
        if len(range_syntax_fields) == 2:
            range_start_inclusive = int(range_syntax_fields[0], base=16)
            range_end_inclusive = int(range_syntax_fields[1], base=16)
            unicode_range = UnicodeRange(
                start=range_start_inclusive, end=range_end_inclusive
            )
        elif len(range_syntax_fields) == 1:
            codepoint = int(range_syntax_fields[0], base=16)
            unicode_range = UnicodeRange(start=codepoint, end=codepoint)
        else:
            raise ValueError(f"malformed line: {line}")
        range_and_script_pairs.append((unicode_range, script_name))
    return range_and_script_pairs


def prepare_unicode_blocks(args: argparse.Namespace) -> list[UnicodeBlock]:
    blocks = parse_blocks_txt(
        pathlib.Path(args.unicode_directory) / "ucd" / "Blocks.txt"
    )
    range_and_script_pairs = parse_scripts_txt(
        pathlib.Path(args.unicode_directory) / "ucd" / "Scripts.txt"
    )
    for block in blocks:
        working_dict: dict[str, int] = {}
        for pair in range_and_script_pairs:
            intersection = block.range.intersect_size(pair[0])
            if intersection > 0:
                working_dict[pair[1]] = (
                    working_dict.setdefault(pair[1], 0) + intersection
                )
        items = [item for item in working_dict.items()]
        items = sorted(items, key=lambda pair: pair[1], reverse=True)

        total = 0
        for item in items:
            total += item[1]

        for item in items:
            block.scripts.append(
                UnicodeBlockScriptStatistics(
                    script_name=item[0],
                    count=item[1],
                    total=total,
                )
            )
    return blocks


def cmd_list_unicode_blocks(args: argparse.Namespace):
    blocks = prepare_unicode_blocks(args)
    for block in blocks:
        print(block, end="")


def prepare_unicode_scripts(args: argparse.Namespace) -> list[UnicodeScript]:
    range_and_script_pairs = parse_scripts_txt(
        pathlib.Path(args.unicode_directory) / "ucd" / "Scripts.txt"
    )

    range_and_script_pairs_combined: list[tuple[UnicodeRange, str]] = []
    for pair in range_and_script_pairs:
        if len(range_and_script_pairs_combined) == 0:
            range_and_script_pairs_combined.append(pair)
        else:
            did_combine = False
            last_pair = range_and_script_pairs_combined[-1]
            if last_pair[1] == pair[1]:
                combined_range = last_pair[0].combine_range(pair[0])
                if combined_range is not None:
                    range_and_script_pairs_combined[-1] = (combined_range, pair[1])
                    did_combine = True
            if not did_combine:
                range_and_script_pairs_combined.append(pair)

    scripts_set = set()
    for pair in range_and_script_pairs_combined:
        scripts_set.add(pair[1])

    scripts: list[UnicodeScript] = []
    for script_name in scripts_set:
        total = 0
        ranges: list[UnicodeRange] = []
        for pair in range_and_script_pairs_combined:
            if script_name == pair[1]:
                total += pair[0].size
                ranges.append(pair[0])
        scripts.append(
            UnicodeScript(
                script_name=script_name,
                total_size=total,
                ranges=ranges,
            )
        )
    scripts = sorted(scripts, key=lambda script: script.script_name)
    return scripts


def cmd_list_unicode_scripts(args: argparse.Namespace):
    scripts = prepare_unicode_scripts(args)
    for script in scripts:
        print(script, end="")


def codepoints_to_unicode_ranges(codepoints: list[int]) -> list[UnicodeRange]:
    out: list[UnicodeRange] = []
    for codepoint in codepoints:
        if len(out) == 0:
            out.append(UnicodeRange(start=codepoint, end=codepoint))
        else:
            combined_range = out[-1].combine_codepoint(codepoint)
            if combined_range is not None:
                out[-1] = combined_range
            else:
                out.append(UnicodeRange(start=codepoint, end=codepoint))
    return out


def prepare_fonts_ranges(raw_paths: list[str]) -> list[UnicodeRange]:
    overlapping_ranges: list[UnicodeRange] = []
    for path in raw_paths:
        path_to_font = pathlib.Path(path).expanduser()

        try:
            collection = fontTools.ttLib.TTCollection(str(path_to_font))
            font = collection.fonts[0]
        except fontTools.ttLib.TTLibError:
            font = fontTools.ttLib.TTFont(str(path_to_font))

        try:
            cmap: fontTools.ttLib.tables._c_m_a_p.table__c_m_a_p = font["cmap"]
        except KeyError:
            raise TypeError(f"cmap not found: {path_to_font}")

        target: fontTools.ttLib.tables._c_m_a_p.CmapSubtable | None = None
        if target is None:
            for table in cmap.tables:
                # platformID 3 means Windows
                # platEncID 10 means Unicode full repertoire
                # format 12 is a must when platformID == 3 and platEncID == 10.
                # See https://learn.microsoft.com/en-us/typography/opentype/spec/cmap#windows-platform-platform-id--3
                if (
                    table.platformID == 3
                    and table.platEncID == 10
                    and table.format == 12
                ):
                    target = table
        if target is None:
            for table in cmap.tables:
                # platformID 3 means Windows
                # platEncID 1 means Unicode BMP
                # format 4 is a must when platformID == 3 and platEncID == 1.
                # See https://learn.microsoft.com/en-us/typography/opentype/spec/cmap#windows-platform-platform-id--3
                if table.platformID == 3 and table.platEncID == 1 and table.format == 4:
                    target = table
        if target is None:
            raise TypeError(f"cmap not found: {path_to_font}")

        codepoint_to_name: dict[int, str] = target.cmap
        codepoints = list(codepoint_to_name.keys())
        codepoints = sorted(codepoints, key=lambda codepoint: codepoint)
        overlapping_ranges.extend(codepoints_to_unicode_ranges(codepoints))

    overlapping_ranges = sorted(
        overlapping_ranges, key=lambda range: (range.start, -range.end)
    )

    ranges: list[UnicodeRange] = []
    for r in overlapping_ranges:
        if len(ranges) == 0:
            ranges.append(r)
        else:
            union = ranges[-1].union(r)
            if union is not None:
                ranges[-1] = union
            else:
                ranges.append(r)

    for idx, r in enumerate(ranges):
        if idx > 0 and r.intersect(ranges[idx - 1]) is not None:
            raise TypeError("ranges must be non-overlapping")

    return ranges


def cmd_inspect_font_coverage_by_blocks(args: argparse.Namespace):
    blocks = prepare_unicode_blocks(args)
    ranges = prepare_fonts_ranges(args.fonts)

    block_coverages: list[tuple[UnicodeBlock, int]] = []
    for block in blocks:
        count = 0
        for range in ranges:
            count += block.range.intersect_size(range)
        block_coverages.append((block, count))

    for coverage in block_coverages:
        if coverage[1] > 0:
            print(
                f"{coverage[0].block_name} ({coverage[0].range.start:04X}..{coverage[0].range.end:04X}) {coverage[1]}/{coverage[0].size()} {coverage[1] / coverage[0].size() * 100:.1f}%"
            )


def cmd_inspect_font_coverage_by_scripts(args: argparse.Namespace):
    scripts = prepare_unicode_scripts(args)
    ranges = prepare_fonts_ranges(args.fonts)

    script_coverages: list[tuple[str, int, int, list[tuple[UnicodeRange, int]]]] = []
    for script in scripts:
        coverage_in_this_script: list[tuple[UnicodeRange, int]] = []
        count_in_this_script = 0
        for script_range in script.ranges:
            count_in_this_range = 0
            for font_range in ranges:
                size = script_range.intersect_size(font_range)
                count_in_this_range += size
                count_in_this_script += size
            coverage_in_this_script.append((script_range, count_in_this_range))
        script_coverages.append(
            (
                script.script_name,
                count_in_this_script,
                script.total_size,
                coverage_in_this_script,
            )
        )

    for coverage in script_coverages:
        if coverage[1] > 0:
            print(
                f"{coverage[0]} {coverage[1]}/{coverage[2]} {coverage[1] / coverage[2] * 100:.1f}%"
            )
            for range, count in coverage[3]:
                print(
                    f"  {range.start:04X}..{range.end:04X} {count}/{range.size} {count / range.size * 100:.1f}%"
                )


def load_font_faces(
    path: pathlib.Path,
) -> tuple[fontTools.ttLib.TTCollection | None, list[fontTools.ttLib.TTFont]]:
    # recalcBBoxes=False keeps the stored bounding boxes.
    # Otherwise, save() recomputes them, which takes minutes for CJK fonts.
    # patch_cjk_font_face shifts glyphs horizontally, and updates the affected bounding boxes itself.
    with open(path, "rb") as f:
        magic = f.read(4)
    if magic == b"ttcf":
        # Do not use shareTables=True. Faces sharing a table object break in subtle ways.
        # For example, faces may share a post table without names, yet have different glyph orders,
        # because the glyph names are then derived from the cmap of each face.
        # Each face gets its own table objects, and TTCollection.save() shares identical tables again.
        collection = fontTools.ttLib.TTCollection(str(path), recalcBBoxes=False)
        return collection, list(collection.fonts)
    return None, [fontTools.ttLib.TTFont(str(path), recalcBBoxes=False)]


@dataclasses.dataclass
class ReferenceMetrics:
    """The metrics of the reference font, in em. descender is positive."""

    half_width: fractions.Fraction
    ascender: fractions.Fraction
    descender: fractions.Fraction
    line_gap: fractions.Fraction


def read_reference_metrics(path: pathlib.Path) -> ReferenceMetrics:
    _, fonts = load_font_faces(path)
    font = fonts[0]
    upm = font["head"].unitsPerEm  # ty: ignore[missing-attribute]  # pyrefly: ignore[missing-attribute]
    cmap = font.getBestCmap()
    if cmap is None:
        raise ValueError(f"{path}: no Unicode cmap")
    space = cmap[0x20]
    hhea = font["hhea"]
    return ReferenceMetrics(
        half_width=fractions.Fraction(font["hmtx"][space][0], upm),
        ascender=fractions.Fraction(hhea.ascent, upm),
        descender=fractions.Fraction(-hhea.descent, upm),
        line_gap=fractions.Fraction(hhea.lineGap, upm),  # ty: ignore[missing-attribute]  # pyrefly: ignore[missing-attribute]
    )


# Fonts built by Apple carry these private entries in the `meta` table.
# CoreText trusts the attributes cached in them over isFixedPitch.
APPLE_METADATA_TAGS = ("appl", "bild")


def check_cjk_font_face(path: pathlib.Path, index: int, font: fontTools.ttLib.TTFont):
    where = f"{path}: face {index} ({font['name'].getDebugName(4)})"
    has_glyf = "glyf" in font
    has_cff = "CFF " in font
    has_cff2 = "CFF2" in font
    is_variable = "fvar" in font
    # These are the formats where CoreText was verified to report the font as monospace
    # after setting isFixedPitch.
    # CoreText ignores isFixedPitch in CID-keyed CFF, and in some variable TrueType fonts.
    # For CFF2, CoreText was also verified to scale glyphs by head.unitsPerEm, not by FontMatrix.
    is_static_truetype = has_glyf and not has_cff and not has_cff2 and not is_variable
    is_variable_cff2 = has_cff2 and not has_glyf and not has_cff and is_variable
    if not (is_static_truetype or is_variable_cff2):
        raise ValueError(
            f"{where}: only static TrueType (glyf) and variable CFF2 fonts are supported"
        )
    if "MVAR" in font:
        raise ValueError(
            f"{where}: MVAR is not supported because it may vary the vertical metrics"
        )
    if "meta" in font and any(
        tag in cast(dict[str, object], font["meta"].data) for tag in APPLE_METADATA_TAGS
    ):
        raise ValueError(f"{where}: fonts with Apple metadata are not supported")
    # Other tables may hold horizontal positions that become wrong after shifting glyphs.
    unknown_tables = set(font.keys()) - KNOWN_TABLES
    if unknown_tables:
        raise ValueError(f"{where}: unsupported tables {sorted(unknown_tables)}")
    if "GDEF" in font:
        lig_caret_list = font["GDEF"].table.LigCaretList
        if lig_caret_list is not None and lig_caret_list.LigGlyphCount > 0:
            raise ValueError(f"{where}: GDEF ligature carets are not supported")


# The tables that patch_cjk_font_face either updates, or knows to be unaffected
# by shifting glyphs horizontally.
KNOWN_TABLES = {
    "GlyphOrder",
    # Updated.
    "BASE",
    "CFF2",
    "GPOS",
    "OS/2",
    "glyf",
    "head",
    "hhea",
    "hmtx",
    "post",
    "name",
    # Checked to be unaffected.
    "HVAR",
    # Unaffected.
    "DSIG",
    "FFTM",
    "GDEF",
    "GSUB",
    "STAT",
    "VORG",
    "VVAR",
    "avar",
    "cmap",
    "cvt ",
    "fpgm",
    "fvar",
    "gasp",
    # typos:ignore-next-line
    "loca",
    "maxp",
    "meta",
    "prep",
    "vhea",
    "vmtx",
}


# The range of head.unitsPerEm allowed by the OpenType spec.
MIN_UNITS_PER_EM = 16
MAX_UNITS_PER_EM = 16384


@dataclasses.dataclass
class ColumnLayout:
    """
    ColumnLayout maps a glyph that spans N columns of half-width glyphs
    to its new advance, and to how far it moves right to stay centred.
    """

    old_half: int
    new_half: int

    def columns(self, advance: int) -> int | None:
        if advance > 0 and advance % self.old_half == 0:
            return advance // self.old_half
        return None

    def advance(self, columns: int) -> int:
        return columns * self.new_half

    def shift(self, columns: int) -> int:
        # Round down, so a glyph whose cell grows by an odd number of units is half a unit left of the centre.
        return columns * (self.new_half - self.old_half) // 2


@dataclasses.dataclass
class GlyphShift:
    old_advance: int
    new_advance: int
    dx: int


def plan_glyph_shifts(
    font: fontTools.ttLib.TTFont, layout: ColumnLayout
) -> dict[str, GlyphShift]:
    """
    plan_glyph_shifts returns the glyphs whose advance is N columns, by glyph name.
    The other glyphs (e.g. zero-width marks, proportional glyphs) keep their advance and position.
    """
    shifts: dict[str, GlyphShift] = {}
    for name, (advance, _) in font["hmtx"].metrics.items():
        columns = layout.columns(advance)
        if columns is not None:
            shifts[name] = GlyphShift(
                old_advance=advance,
                new_advance=layout.advance(columns),
                dx=layout.shift(columns),
            )
    return shifts


def check_advance_variations(
    where: str, font: fontTools.ttLib.TTFont, shifts: dict[str, GlyphShift]
):
    """
    check_advance_variations ensures that no N-column glyph has a varying advance.
    Otherwise, the glyph would not be N columns wide in other instances of a variable font.
    """
    if "HVAR" not in font:
        return
    hvar = font["HVAR"].table
    var_data = hvar.VarStore.VarData
    for name in shifts:
        if hvar.AdvWidthMap is not None:
            var_idx = hvar.AdvWidthMap.mapping[name]
        else:
            # Without a mapping, the glyph ID is the inner index of the first VarData.
            var_idx = font.getGlyphID(name)
        outer, inner = var_idx >> 16, var_idx & 0xFFFF
        if any(var_data[outer].Item[inner]):
            raise ValueError(f"{where}: the advance of {name} varies")


def shift_glyf(
    where: str, font: fontTools.ttLib.TTFont, shifts: dict[str, GlyphShift]
) -> dict[str, int]:
    """
    shift_glyf moves the outlines in the glyf table by SHIFTS.
    It returns how far the left edge of each glyph moved, by glyph name.
    """
    glyf_module = fontTools.ttLib.tables._g_l_y_f
    glyf = font["glyf"]
    hmtx = font["hmtx"]
    old_x_min: dict[str, int] = {}
    composites = []
    for name in font.getGlyphOrder():
        glyph = glyf[name]
        if glyph.numberOfContours == 0:
            continue
        old_x_min[name] = glyph.xMin
        shift = shifts.get(name)
        dx = shift.dx if shift is not None else 0
        if not glyph.isComposite():
            glyph.coordinates.translate((dx, 0))
            glyph.xMin += dx
            glyph.xMax += dx
            continue
        composites.append(glyph)
        # A component glyph moves by its own shift, so the offset makes up the difference.
        for component in glyph.components:
            if hasattr(component, "firstPt"):
                raise ValueError(
                    f"{where}: {name} positions a component by matching points"
                )
            if (
                component.flags & glyf_module.USE_MY_METRICS
                and hmtx[component.glyphName][0] != hmtx[name][0]
            ):
                raise ValueError(
                    f"{where}: {name} uses the metrics of {component.glyphName}, which has a different advance"
                )
            component_shift = shifts.get(component.glyphName)
            component_dx = component_shift.dx if component_shift is not None else 0
            if hasattr(component, "transform"):
                # Rasterizers disagree on whether the offset is transformed, unless a flag says it is not.
                if not component.flags & glyf_module.UNSCALED_COMPONENT_OFFSET:
                    raise ValueError(
                        f"{where}: {name} has a transformed component without UNSCALED_COMPONENT_OFFSET"
                    )
                # The transform also applies to the shift of the component glyph.
                # The offset is an integer, so the component may end up half a unit off.
                (xx, xy), _ = component.transform
                component.x = round(component.x + dx - xx * component_dx)
                component.y = round(component.y - xy * component_dx)
            else:
                component.x += dx - component_dx
    for glyph in composites:
        glyph.recalcBounds(glyf)
    return {name: glyf[name].xMin - x_min for name, x_min in old_x_min.items()}


# Vertical stem hints hold x coordinates, and subroutines may be shared by glyphs that move by different amounts.
# Shifting them is not implemented, because Noto Sans Mono CJK VF has neither.
CFF2_UNSUPPORTED_OPERATORS = {
    "hstem",
    "hstemhm",
    "vstem",
    "vstemhm",
    "hintmask",
    "cntrmask",
    "callsubr",
    "callgsubr",
}


def shift_cff2(
    where: str, font: fontTools.ttLib.TTFont, shifts: dict[str, GlyphShift]
) -> dict[str, int]:
    """
    shift_cff2 moves the outlines in the CFF2 table by SHIFTS.
    It returns how far the left edge of each glyph moved, by glyph name.

    Every point in a charstring is relative to the previous one, so moving the first moveto moves the glyph.
    """
    char_strings = font["CFF2"].cff.topDictIndex[0].CharStrings
    deltas: dict[str, int] = {}
    for name, shift in shifts.items():
        if shift.dx == 0:
            continue
        char_string = char_strings[name]
        char_string.decompile()
        operators = {token for token in char_string.program if isinstance(token, str)}
        unsupported = operators & CFF2_UNSUPPORTED_OPERATORS
        if unsupported:
            raise ValueError(f"{where}: {name} uses {sorted(unsupported)}")
        commands = fontTools.cffLib.specializer.programToCommands(
            char_string.program, getNumRegions=char_string.private.getNumRegions
        )
        if shift_first_moveto(where, name, commands, shift.dx):
            char_string.setProgram(
                fontTools.cffLib.specializer.commandsToProgram(commands)
            )
            deltas[name] = shift.dx
    return deltas


def shift_first_moveto(
    where: str, name: str, commands: list[tuple[str, list]], dx: int
) -> bool:
    """
    shift_first_moveto adds DX to the x of the first moveto in COMMANDS.
    It returns False if the glyph has no outline.
    """

    def add(operand, dx: int):
        # A blended operand is a list of the default values, the deltas, and the count.
        # The first item is the default value of the first operand.
        if isinstance(operand, list):
            return [operand[0] + dx, *operand[1:]]
        return operand + dx

    for i, (operator, operands) in enumerate(commands):
        if operator == "vsindex":
            continue
        if operator in ("rmoveto", "hmoveto"):
            commands[i] = (operator, [add(operands[0], dx), *operands[1:]])
        elif operator == "vmoveto":
            commands[i] = ("rmoveto", [dx, *operands])
        else:
            raise ValueError(f"{where}: {name} starts with {operator!r}, not a moveto")
        return True
    return False


def shift_x_once(
    where: str,
    shifted: dict[int, tuple[object, int]],
    obj: object,
    attr: str,
    dx: int,
):
    """
    shift_x_once adds DX to OBJ.ATTR, unless OBJ was shifted before.
    A table may share OBJ among glyphs, so SHIFTED records the objects already shifted, by id.
    """
    previous = shifted.get(id(obj))
    if previous is not None:
        if previous[1] != dx:
            raise ValueError(
                f"{where}: a {type(obj).__name__} is shared by glyphs that move by different amounts"
            )
        return
    shifted[id(obj)] = (obj, dx)
    setattr(obj, attr, getattr(obj, attr) + dx)


# GPOS lookup types, see https://learn.microsoft.com/typography/opentype/spec/gpos
GPOS_SINGLE_ADJUSTMENT = 1
GPOS_MARK_TO_BASE = 4
VALUE_FORMAT_X_PLACEMENT = 0x0001
VALUE_FORMAT_X_ADVANCE = 0x0004


def shift_gpos(
    where: str,
    font: fontTools.ttLib.TTFont,
    shifts: dict[str, GlyphShift],
    layout: ColumnLayout,
    shifted: dict[int, tuple[object, int]],
):
    gpos = font["GPOS"].table
    for lookup_index, lookup in enumerate(gpos.LookupList.Lookup):
        for subtable in lookup.SubTable:
            if lookup.LookupType == GPOS_SINGLE_ADJUSTMENT:
                shift_single_pos(where, subtable, shifts, layout)
            elif lookup.LookupType == GPOS_MARK_TO_BASE:
                shift_mark_base_pos(where, subtable, shifts, shifted)
            else:
                raise ValueError(
                    f"{where}: GPOS lookup {lookup_index} has the unsupported type {lookup.LookupType}"
                )


def shift_single_pos(
    where: str,
    subtable,
    shifts: dict[str, GlyphShift],
    layout: ColumnLayout,
):
    """
    shift_single_pos updates the adjustments of the N-column glyphs.

    An adjustment that makes a glyph M columns wide (e.g. halt, which makes full-width punctuation half-width)
    makes it M new columns wide.
    The glyph keeps its place in the narrowed cell, plus half the width that M columns gain.
    An adjustment that keeps the advance (e.g. vertical positioning in vert) stays the same.
    """
    glyphs = subtable.Coverage.glyphs
    if not any(glyph in shifts for glyph in glyphs):
        return
    if subtable.Format == 1:
        values = [subtable.Value] * len(glyphs)
    else:
        values = subtable.Value
    new_values = []
    for glyph, value in zip(glyphs, values):
        shift = shifts.get(glyph)
        if shift is None:
            new_values.append(value)
            continue
        adjusted = shift.old_advance + getattr(value, "XAdvance", 0)
        columns = layout.columns(adjusted)
        if columns is None:
            raise ValueError(
                f"{where}: GPOS adjusts the advance of {glyph} to {adjusted}, which is not a multiple of {layout.old_half}"
            )
        new_value = copy.copy(value)
        new_value.XAdvance = layout.advance(columns) - shift.new_advance
        new_value.XPlacement = (
            getattr(value, "XPlacement", 0) + layout.shift(columns) - shift.dx
        )
        if new_value.XAdvance != 0:
            subtable.ValueFormat |= VALUE_FORMAT_X_ADVANCE
        if new_value.XPlacement != 0:
            subtable.ValueFormat |= VALUE_FORMAT_X_PLACEMENT
        new_values.append(new_value)
    # Format 1 has one value for all glyphs, but the values may now differ.
    subtable.Format = 2
    subtable.Value = new_values
    subtable.ValueCount = len(new_values)


def shift_mark_base_pos(
    where: str,
    subtable,
    shifts: dict[str, GlyphShift],
    shifted: dict[int, tuple[object, int]],
):
    """shift_mark_base_pos moves the anchors along with their glyphs."""
    if subtable.Format != 1:
        raise ValueError(
            f"{where}: GPOS mark-to-base format {subtable.Format} is not supported"
        )

    def dx_of(glyph: str) -> int:
        shift = shifts.get(glyph)
        return shift.dx if shift is not None else 0

    for glyph, mark_record in zip(
        subtable.MarkCoverage.glyphs, subtable.MarkArray.MarkRecord
    ):
        shift_x_once(
            where, shifted, mark_record.MarkAnchor, "XCoordinate", dx_of(glyph)
        )
    for glyph, base_record in zip(
        subtable.BaseCoverage.glyphs, subtable.BaseArray.BaseRecord
    ):
        for anchor in base_record.BaseAnchor:
            if anchor is not None:
                shift_x_once(where, shifted, anchor, "XCoordinate", dx_of(glyph))


def shift_base(
    where: str,
    font: fontTools.ttLib.TTFont,
    dx: int,
    shifted: dict[int, tuple[object, int]],
):
    """
    shift_base moves the baselines for vertical text by DX.
    They are x coordinates in the em box of a full-width glyph, which moves right by DX.
    The baselines for horizontal text are y coordinates, which do not change.
    """
    axis = font["BASE"].table.VertAxis
    if axis is None:
        return
    for record in axis.BaseScriptList.BaseScriptRecord:
        script = record.BaseScript
        if script.DefaultMinMax is not None or script.BaseLangSysCount > 0:
            raise ValueError(f"{where}: BASE min/max extents are not supported")
        if script.BaseValues is None:
            continue
        for coord in script.BaseValues.BaseCoord:
            if coord.Format == 2:
                raise ValueError(
                    f"{where}: BASE coordinates on glyph points are not supported"
                )
            shift_x_once(where, shifted, coord, "Coordinate", dx)


def recalc_horizontal_extents(font: fontTools.ttLib.TTFont):
    """
    recalc_horizontal_extents recalculates the horizontal extents in head and hhea,
    the same way as fontTools does when recalcBBoxes=True.
    """
    bounds: dict[str, tuple[int, int]] = {}
    if "glyf" in font:
        glyf = font["glyf"]
        for name in font.getGlyphOrder():
            glyph = glyf[name]
            if glyph.numberOfContours != 0:
                bounds[name] = (glyph.xMin, glyph.xMax)
    else:
        char_strings = font["CFF2"].cff.topDictIndex[0].CharStrings
        for name in font.getGlyphOrder():
            b = char_strings[name].calcBounds(char_strings)
            if b is not None:
                bounds[name] = (math.floor(b[0]), math.ceil(b[2]))
    if not bounds:
        raise ValueError("no glyph has an outline")

    hmtx = font["hmtx"]
    head = font["head"]
    head.xMin = min(x_min for x_min, _ in bounds.values())
    head.xMax = max(x_max for _, x_max in bounds.values())
    hhea = font["hhea"]
    hhea.advanceWidthMax = max(advance for advance, _ in hmtx.metrics.values())
    left_side_bearings = []
    right_side_bearings = []
    extents = []
    for name, (x_min, x_max) in bounds.items():
        advance, lsb = hmtx[name]
        left_side_bearings.append(lsb)
        right_side_bearings.append(advance - lsb - (x_max - x_min))
        extents.append(lsb + (x_max - x_min))
    hhea.minLeftSideBearing = min(left_side_bearings)
    hhea.minRightSideBearing = min(right_side_bearings)
    hhea.xMaxExtent = max(extents)


def patch_cjk_font_face(
    path: pathlib.Path,
    index: int,
    font: fontTools.ttLib.TTFont,
    reference: ReferenceMetrics,
    scale: fractions.Fraction,
):
    """
    patch_cjk_font_face makes every glyph of FONT that spans N half-width columns
    exactly as wide as N half-width glyphs of the reference font,
    and copies the vertical metrics of the reference font.

    The width of the columns and the size of the glyphs are independent.
    The advance of an N-column glyph becomes N times the half width of the reference font,
    and the glyph moves right by half the added width, to stay centred.
    SCALE enlarges the glyphs by lowering head.unitsPerEm.
    e.g. at scale 1, a full-width glyph of a 1em font stays 1em, centred in a 1.2em cell.

    Units per em and advances are integers, so the cells are only approximately as wide as intended.
    e.g. Jigmo has 1024 units per em, so a half-width cell is 614 units (0.5996em) instead of 0.6em.
    Emacs (NS build) draws a glyph of a monospace font N space widths wide, in whole pixels.
    The rounding error is too small to change the space width in pixels at any practical size.
    """
    where = f"{path}: face {index} ({font['name'].getDebugName(4)})"
    upm = font["head"].unitsPerEm  # ty: ignore[missing-attribute]  # pyrefly: ignore[missing-attribute]
    cmap = font.getBestCmap()
    if cmap is None:
        raise ValueError(f"{where}: no Unicode cmap")
    hmtx = font["hmtx"]
    half = hmtx[cmap[0x20]][0]
    full = hmtx[cmap[0x4E00]][0]
    if full != 2 * half:
        raise ValueError(
            f"{where}: U+4E00 is {full} wide, which is not 2 times the width of U+0020 ({half})"
        )

    new_upm = round(upm / scale)
    if not (MIN_UNITS_PER_EM <= new_upm <= MAX_UNITS_PER_EM):
        raise ValueError(f"{where}: the new units per em {new_upm} is out of range")
    new_half = round(reference.half_width * new_upm)
    if new_half < half:
        raise ValueError(
            f"{where}: at scale {scale}, U+0020 ({half} units) is wider than "
            f"a half-width glyph of the reference font ({new_half} units)"
        )
    font["head"].unitsPerEm = new_upm  # ty: ignore[missing-attribute]  # pyrefly: ignore[missing-attribute]

    layout = ColumnLayout(old_half=half, new_half=new_half)
    shifts = plan_glyph_shifts(font, layout)
    check_advance_variations(where, font, shifts)
    if "glyf" in font:
        lsb_deltas = shift_glyf(where, font, shifts)
    else:
        lsb_deltas = shift_cff2(where, font, shifts)
    for name, shift in shifts.items():
        hmtx[name] = (shift.new_advance, hmtx[name][1])
    for name, delta in lsb_deltas.items():
        advance, lsb = hmtx[name]
        hmtx[name] = (advance, lsb + delta)
    shifted: dict[int, tuple[object, int]] = {}
    if "GPOS" in font:
        shift_gpos(where, font, shifts, layout, shifted)
    if "BASE" in font:
        shift_base(where, font, layout.shift(2), shifted)
    recalc_horizontal_extents(font)

    # Round down, so that this font never makes a line taller than the reference font does.
    ascender = math.floor(reference.ascender * new_upm)
    descender = math.floor(reference.descender * new_upm)
    line_gap = math.floor(reference.line_gap * new_upm)
    hhea = font["hhea"]
    hhea.ascent = ascender
    hhea.descent = -descender
    hhea.lineGap = line_gap  # ty: ignore[missing-attribute]  # pyrefly: ignore[missing-attribute]
    os2 = font["OS/2"]
    os2.sTypoAscender = ascender  # ty: ignore[missing-attribute]  # pyrefly: ignore[missing-attribute]
    os2.sTypoDescender = -descender  # ty: ignore[missing-attribute]  # pyrefly: ignore[missing-attribute]
    os2.sTypoLineGap = line_gap  # ty: ignore[missing-attribute]  # pyrefly: ignore[missing-attribute]
    os2.usWinAscent = ascender  # ty: ignore[missing-attribute]  # pyrefly: ignore[missing-attribute]
    os2.usWinDescent = descender  # ty: ignore[missing-attribute]  # pyrefly: ignore[missing-attribute]
    os2.recalcAvgCharWidth(font)

    # CoreText reports the font as monospace with this flag.
    # Emacs (NS build) then draws a glyph whose advance is N times the space width
    # exactly N space widths wide.
    font["post"].isFixedPitch = 1  # ty: ignore[missing-attribute]  # pyrefly: ignore[missing-attribute]

    print(f"face {index} ({font['name'].getDebugName(4)}):")
    print(
        f"  unitsPerEm {upm} -> {new_upm}, so the glyphs are {float(fractions.Fraction(upm, new_upm)):.4f} times as large"
    )
    print(
        f"  U+0020 is {half} -> {new_half} wide, so U+4E00 is {float(fractions.Fraction(2 * new_half, new_upm)):.4f}em wide"
    )
    print(
        f"  {len(shifts)} glyphs are N columns wide, and move right by {layout.shift(1)} units per column"
    )
    print(f"  ascender={ascender} descender={-descender} lineGap={line_gap}")


# name table IDs, see https://learn.microsoft.com/typography/opentype/spec/name
NAME_ID_UNIQUE = 3
NAME_ID_FULL = 4
NAME_ID_POSTSCRIPT = 6
NAME_ID_MAC_FULL = 18
NAME_ID_VARIATIONS_POSTSCRIPT_PREFIX = 25
FAMILY_NAME_IDS = (1, 16, 21)  # family, typographic family, WWS family
FULL_NAME_IDS = (NAME_ID_FULL, NAME_ID_MAC_FULL)
POSTSCRIPT_NAME_MAX_LENGTH = 63
NO_NAME_ID = 0xFFFF


def rename_postscript(name: str, suffix: str) -> str:
    """Insert SUFFIX after the family part: Family-Style -> FamilySUFFIX-Style."""
    family, dash, style = name.partition("-")
    return f"{family}{suffix}{dash}{style}"


def rename_font_face(
    path: pathlib.Path,
    index: int,
    font: fontTools.ttLib.TTFont,
    suffix: str,
) -> dict[str, str]:
    """
    rename_font_face gives FONT new family and PostScript names.
    It returns a dict from old PostScript names to new PostScript names.
    """
    where = f"{path}: face {index} ({font['name'].getDebugName(4)})"
    name_table = font["name"]

    postscript_name_ids = {NAME_ID_POSTSCRIPT, NAME_ID_VARIATIONS_POSTSCRIPT_PREFIX}
    if "fvar" in font:
        # Each named instance of a variable font (e.g. Medium, Bold) has its own PostScript name.
        for instance in font["fvar"].instances:
            if instance.postscriptNameID != NO_NAME_ID:
                postscript_name_ids.add(instance.postscriptNameID)

    def family_of(record) -> str | None:
        # The family that a full name starts with, from the same platform and language.
        for name_id in (16, 1):
            family = name_table.getName(
                name_id, record.platformID, record.platEncID, record.langID
            )
            if family is not None:
                return family.toUnicode()
        return None

    old_postscript_names = {
        (r.platformID, r.platEncID, r.langID): r.toUnicode()
        for r in name_table.names
        if r.nameID == NAME_ID_POSTSCRIPT
    }
    # Compute every new string before changing anything,
    # because full names are derived from the old family names.
    renamed: dict[str, str] = {}
    updates = []
    for record in name_table.names:
        old = record.toUnicode()
        if record.nameID in FAMILY_NAME_IDS:
            new = f"{old} {suffix}"
        elif record.nameID in FULL_NAME_IDS:
            family = family_of(record)
            # Compare case-insensitively, because some fonts differ only in case,
            # e.g. D2Coding has the family 'D2Coding ligature' and the full name 'D2Coding Ligature'.
            if family is None or not old.lower().startswith(family.lower()):
                raise ValueError(
                    f"{where}: full name {old!r} does not start with its family name {family!r}"
                )
            new = f"{old[: len(family)]} {suffix}{old[len(family) :]}"
        elif record.nameID in postscript_name_ids:
            new = rename_postscript(old, suffix)
            if len(new) > POSTSCRIPT_NAME_MAX_LENGTH:
                raise ValueError(
                    f"{where}: PostScript name {new!r} is longer than {POSTSCRIPT_NAME_MAX_LENGTH} characters"
                )
            renamed[old] = new
        elif record.nameID == NAME_ID_UNIQUE:
            # The unique ID usually embeds the PostScript name. Make it unique too.
            old_postscript_name = old_postscript_names.get(
                (record.platformID, record.platEncID, record.langID)
            )
            if old_postscript_name is not None and old_postscript_name in old:
                new = old.replace(
                    old_postscript_name, rename_postscript(old_postscript_name, suffix)
                )
            else:
                new = f"{old};{suffix}"
        else:
            continue
        updates.append((record, new))
    for record, new in updates:
        record.string = new
    return renamed


def cmd_patch_cjk_font(args: argparse.Namespace):
    suffix: str = args.family_suffix
    if not (suffix.isascii() and suffix.isalnum()):
        # It goes into PostScript names, which allow neither spaces nor hyphens here.
        raise ValueError("--family-suffix must contain only ASCII letters and digits")
    scale: fractions.Fraction = args.scale
    if scale <= 0:
        raise ValueError("--scale must be positive")
    input_path = pathlib.Path(args.input).expanduser()
    output_path = pathlib.Path(args.output).expanduser()
    if input_path.resolve() == output_path.resolve():
        raise ValueError("OUTPUT must be different from INPUT")

    reference = read_reference_metrics(pathlib.Path(args.reference).expanduser())
    collection, fonts = load_font_faces(input_path)
    for index, font in enumerate(fonts):
        check_cjk_font_face(input_path, index, font)

    for index, font in enumerate(fonts):
        patch_cjk_font_face(input_path, index, font, reference, scale)

    renamed: dict[str, str] = {}
    for index, font in enumerate(fonts):
        renamed |= rename_font_face(input_path, index, font, suffix)
    for new in renamed.values():
        if new in renamed:
            raise ValueError(
                f"{input_path}: the new PostScript name {new!r} already exists in the font"
            )
    for old, new in renamed.items():
        print(f"renamed {old} -> {new}")

    if collection is not None:
        collection.save(str(output_path), shareTables=True)
    else:
        fonts[0].save(str(output_path))
    print(f"wrote {output_path}")


def main():
    parser = argparse.ArgumentParser(
        description="Some utilities on fonts",
    )
    parser.add_argument(
        "--unicode-directory",
        help="The path to Unicode directory",
        default="~/.nix-profile/share/unicode/18.0.0",
    )

    subcommand = parser.add_subparsers(required=True)

    list_unicode_blocks = subcommand.add_parser(
        "list-unicode-blocks",
        help="List Unicode blocks",
    )
    list_unicode_blocks.set_defaults(command="list-unicode-blocks")

    list_unicode_scripts = subcommand.add_parser(
        "list-unicode-scripts",
        help="List Unicode scripts",
    )
    list_unicode_scripts.set_defaults(command="list-unicode-scripts")

    inspect_font_coverage_by_blocks = subcommand.add_parser(
        "inspect-font-coverage-by-blocks",
        help="Inspect the coverage of the font by Unicode Blocks",
    )
    inspect_font_coverage_by_blocks.set_defaults(
        command="inspect-font-coverage-by-blocks"
    )
    inspect_font_coverage_by_blocks.add_argument(
        "fonts",
        help="The paths to the font files",
        nargs="+",
    )

    inspect_font_coverage_by_scripts = subcommand.add_parser(
        "inspect-font-coverage-by-scripts",
        help="Inspect the coverage of the font by Unicode Scripts",
    )
    inspect_font_coverage_by_scripts.set_defaults(
        command="inspect-font-coverage-by-scripts"
    )
    inspect_font_coverage_by_scripts.add_argument(
        "fonts",
        help="The paths to the font files",
        nargs="+",
    )

    patch_cjk_font = subcommand.add_parser(
        "patch-cjk-font",
        help=(
            "Widen a CJK font so that a full-width glyph is as wide as "
            "2 half-width glyphs of the reference font, with the glyph centred, "
            "copy the line height of the reference font, "
            "and mark the font as fixed-pitch"
        ),
    )
    patch_cjk_font.add_argument(
        "--scale",
        type=fractions.Fraction,
        default=fractions.Fraction(1),
        help=(
            "How much to enlarge the glyphs, e.g. 1.1 (default: 1, the original size). "
            "It does not change the widths."
        ),
    )
    patch_cjk_font.set_defaults(command="patch-cjk-font")
    patch_cjk_font.add_argument(
        "--reference",
        required=True,
        help="The path to the reference font, e.g. JetBrains Mono",
    )
    patch_cjk_font.add_argument(
        "--family-suffix",
        required=True,
        help="The suffix of the new family name, e.g. 'Jigmo' -> 'Jigmo RealMono'",
    )
    patch_cjk_font.add_argument("input", help="The path to the CJK font")
    patch_cjk_font.add_argument("output", help="The path to the patched font")

    args = parser.parse_args()
    match args.command:
        case "list-unicode-blocks":
            cmd_list_unicode_blocks(args)
        case "list-unicode-scripts":
            cmd_list_unicode_scripts(args)
        case "inspect-font-coverage-by-blocks":
            cmd_inspect_font_coverage_by_blocks(args)
        case "inspect-font-coverage-by-scripts":
            cmd_inspect_font_coverage_by_scripts(args)
        case "patch-cjk-font":
            cmd_patch_cjk_font(args)


main()
