.pragma library

function tokens(query) {
    return (query ?? "").toLowerCase().split(/\s+/).filter(word => word !== "");
}

function wordScore(word, title, titleWords, subtitle, keywordWords) {
    if (title.startsWith(word))
        return 4;
    if (titleWords.some(part => part.startsWith(word)))
        return 3;
    if (title.includes(word) || keywordWords.some(part => part.startsWith(word)))
        return 2;
    if (subtitle.includes(word) || keywordWords.some(part => part.includes(word)))
        return 1;
    return 0;
}

function score(query, title, subtitle, keywords) {
    const titleText = (title ?? "").toLowerCase();
    const titleWords = tokens(titleText);
    const subtitleText = (subtitle ?? "").toLowerCase();
    const keywordWords = tokens(keywords);
    let total = 0;
    for (const word of tokens(query)) {
        const best = wordScore(word, titleText, titleWords, subtitleText, keywordWords);
        if (best === 0)
            return 0;
        total += best;
    }
    return total;
}

// entries: [{page, title, subtitle, keywords, section, row}], pages: [{id, title, hint, icon, accent}]
function results(query, pages, entries) {
    const byId = new Map(pages.map(page => [page.id, page]));
    const candidates = pages.map(page => ({
                "page": page.id,
                "title": page.title,
                "subtitle": page.hint
            })).concat(entries);
    return candidates.map((entry, order) => ({
                "entry": entry,
                "order": order,
                "score": score(query, entry.title, entry.subtitle, entry.keywords)
            })).filter(hit => hit.score > 0 && byId.has(hit.entry.page)).sort((a, b) => b.score - a.score || a.order - b.order).map(hit => {
        const page = byId.get(hit.entry.page);
        const isPage = hit.order < pages.length;
        return {
            "page": page.id,
            "title": hit.entry.title,
            "hint": isPage ? page.hint : [page.title, hit.entry.section].filter(part => !!part).join(" · "),
            "icon": page.icon,
            "accent": page.accent,
            "row": hit.entry.row ?? null
        };
    });
}

function collectRows(item, found = [], state = {
        "section": ""
    }) {
    for (const child of item.children) {
        if (!child.visible)
            continue;
        if (child.isSettingsCard === true)
            state.section = child.title;
        if (child.isSettingsRow !== true) {
            collectRows(child, found, state);
            continue;
        }
        if (child.title !== "")
            found.push({
                "row": child,
                "section": state.section
            });
    }
    return found;
}
