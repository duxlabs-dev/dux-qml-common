#!/usr/bin/env -S uv run --script
# /// script
# dependencies = ["fonttools==4.69.1"]
# ///
"""Patch an upstream MaterialSymbolsRounded variable font for DCommon.

usage: scripts/material-symbols.py <upstream.ttf> <output.ttf>

Renames the family so it stays apart from an installed copy, and exposes the
font's clean filled drawings as a FILL feature. The font swaps them in by axis
value, which Qt does not pass to HarfBuzz.
"""

import sys

from fontTools.ttLib import TTFont
from fontTools.ttLib.tables import otTables
from fontTools.varLib.featureVars import sortFeatureList

FAMILY_NAME_IDS = (1, 3, 4, 6)
FEATURE_TAG = "FILL"


def rename_family(font):
    for record in font["name"].names:
        if record.nameID not in FAMILY_NAME_IDS:
            continue
        spaced = record.toUnicode().replace("Material Symbols", "DCommon Material Symbols")
        record.string = spaced.replace("MaterialSymbols", "DCommonMaterialSymbols")


def filled_lookups(gsub):
    [variation] = gsub.FeatureVariations.FeatureVariationRecord
    [substitution] = variation.FeatureTableSubstitution.SubstitutionRecord
    return substitution.Feature.LookupListIndex


def add_fill_feature(font):
    gsub = font["GSUB"].table
    lookups = filled_lookups(gsub)

    record = otTables.FeatureRecord()
    record.FeatureTag = FEATURE_TAG
    record.Feature = otTables.Feature()
    record.Feature.FeatureParams = None
    record.Feature.LookupListIndex = list(lookups)
    record.Feature.LookupCount = len(lookups)

    features = gsub.FeatureList.FeatureRecord
    features.append(record)
    for script in gsub.ScriptList.ScriptRecord:
        languages = [script.Script.DefaultLangSys, *(r.LangSys for r in script.Script.LangSysRecord)]
        for language in languages:
            language.FeatureIndex.append(len(features) - 1)
    sortFeatureList(gsub)


def main():
    source, output = sys.argv[1:]
    font = TTFont(source, recalcTimestamp=False)
    rename_family(font)
    add_fill_feature(font)
    font.save(output, reorderTables=None)


if __name__ == "__main__":
    main()
