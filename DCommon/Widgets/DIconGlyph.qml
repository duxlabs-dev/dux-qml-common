import QtQuick
import qs.DCommon.Common

Text {
    required property real fill
    required property int grade
    required property int weight

    font.family: Fonts.icons
    font.weight: weight
    font.hintingPreference: Font.PreferNoHinting
    font.variableAxes: ({
            "FILL": fill,
            "GRAD": grade,
            "opsz": 24,
            "wght": weight
        })
    // Qt shapes without axis values, so the font's own swap to clean filled drawings never fires
    font.features: ({
            "FILL": fill === 1 ? 1 : 0
        })
    textFormat: Text.PlainText
    wrapMode: Text.WordWrap
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
    renderTypeQuality: {
        switch (Style.textRenderQuality) {
        case Style.TextRenderQuality.Low:
            return Text.LowRenderTypeQuality;
        case Style.TextRenderQuality.Normal:
            return Text.NormalRenderTypeQuality;
        case Style.TextRenderQuality.High:
            return Text.HighRenderTypeQuality;
        case Style.TextRenderQuality.VeryHigh:
            return Text.VeryHighRenderTypeQuality;
        default:
            return Text.DefaultRenderTypeQuality;
        }
    }
}
