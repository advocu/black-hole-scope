.pragma library
// Pure visual formatting, sorting, glossary & projection helpers for Black Hole Scope v1.1.
// Never invents or modifies catalog values; all measurements come from blackholes-data.js.

var GLOSSARY_ITEMS = [
    { term: "M☉",          desc: "Solar mass (multiples of our Sun’s mass)" },
    { term: "ly / Mly",         desc: "Light-year / million light-years (distance light travels in a year)" },
    { term: "AU",               desc: "Astronomical unit (Earth–Sun distance, ~150 million km)" },
    { term: "Horizon",          desc: "Event-horizon diameter (point of no return, assuming no spin)" },
    { term: "Dormant",          desc: "Quiet black hole found via its companion star’s wobble" },
    { term: "X-ray binary",     desc: "Black hole pulling gas from a nearby star, glowing in X-rays" },
    { term: "Merger",           desc: "Two black holes colliding, detected via gravitational waves" },
    { term: "Candidate",        desc: "Suspected black hole not yet dynamically confirmed" }
];

// "?" glossary: compact data sources & updates note shown under the 8 glossary terms.
var DATA_SOURCES_INFO = [
    { term: "Sources", desc: "Official public astronomy catalogs: ESA Gaia DR4, BlackCAT X-ray binary catalog, GWOSC / LIGO-Virgo-KAGRA (GWTC-6.0), GRAVITY & Event Horizon Telescope, van den Bosch SMBH catalog, and Hubble / OGLE" },
    { term: "Updates", desc: "Bundled offline snapshot (Dec 2026). No background network calls or daily polling; data updates ship with new plugin releases" }
];

function dash(v) {
    if (v === null || v === undefined || v === "") return "–";
    return String(v);
}

function plainSource(sourceTitle) {
    if (!sourceTitle) return "–";
    var s = String(sourceTitle);
    if (s.indexOf("Gaia DR4") >= 0) return "ESA Gaia space telescope (DR4, 2026)";
    if (s.indexOf("BlackCAT") >= 0) return "BlackCAT X-ray binary catalog (IAC)";
    if (s.indexOf("GWOSC") >= 0 || s.indexOf("Gravitational Wave") >= 0) return "LIGO / Virgo / KAGRA gravitational-wave catalog (GWOSC)";
    if (s.indexOf("GRAVITY") >= 0) return "GRAVITY interferometer & Event Horizon Telescope";
    if (s.indexOf("Event Horizon Telescope") >= 0) return "Event Horizon Telescope (EHT)";
    if (s.indexOf("Miller-Jones") >= 0) return "VLBA radio parallax & ESA Gaia";
    if (s.indexOf("Sahu") >= 0) return "Hubble & OGLE microlensing survey";
    if (s.indexOf("van den Bosch") >= 0 || s.indexOf("NED") >= 0) return "Published galaxy dynamics & NASA Extragalactic Database";
    return s;
}

function shortType(rec, compact) {
    if (!rec || !rec.type) return "–";
    var t = String(rec.type);
    // Sagittarius A* is catalogued with type "Sgr A*"; show what it is, not its name.
    if (t === "Sgr A*") t = "supermassive";
    if (!compact) {
        if (t === "dormant binary") return "dormant";
        if (t === "X-ray binary") return "X-ray bin";
        if (t === "microlensing") return "microlens";
        if (t === "supermassive") return "supermassive";
        return t;
    }
    if (t === "dormant binary") return "dorm";
    if (t === "X-ray binary") return "X-ray";
    if (t === "microlensing") return "micro";
    if (t === "supermassive") return "SMBH";
    return t;
}

function shortConstellation(c) {
    if (!c) return "–";
    var map = {
        "Camelopardalis": "Cam", "Capricornus": "Cap", "Canis Major": "CMa",
        "Centaurus": "Cen", "Cassiopeia": "Cas", "Cygnus": "Cyg",
        "Monoceros": "Mon", "Ophiuchus": "Oph", "Sagittarius": "Sgr",
        "Scorpius": "Sco", "Aquila": "Aql", "Fornax": "For",
        "Carina": "Car", "Vulpecula": "Vul", "Norma": "Nor",
        "Musca": "Mus", "Lupus": "Lup", "Ara": "Ara", "Perseus": "Per",
        "Puppis": "Pup", "Vela": "Vel", "Circinus": "Cir", "Draco": "Dra",
        "Triangulum Australe": "TrA", "Taurus": "Tau", "Gemini": "Gem",
        "Orion": "Ori", "Scutum": "Sct", "Serpens": "Ser", "Pegasus": "Peg",
        "Lyra": "Lyr", "Hercules": "Her", "Aries": "Ari", "Pisces": "Psc",
        "Virgo": "Vir", "Leo": "Leo", "Triangulum": "Tri", "Andromeda": "And",
        "Ursa Major": "UMa", "Canes Venatici": "CVn", "Coma Berenices": "Com",
        "Sextans": "Sex"
    };
    return map[c] || (c.length > 8 ? c.slice(0, 7) + "." : c);
}

function shortFoundBy(rec) {
    if (!rec) return "–";
    var m = String(rec.method || "");
    var s = String(rec.source_title || "");
    if (rec.type === "merger" || m.indexOf("Gravitational waves") >= 0) {
        return "GWOSC merger";
    }
    if (m.indexOf("Gaia") >= 0 || s.indexOf("Gaia") >= 0) {
        return "Gaia DR4";
    }
    if (m.indexOf("microlensing") >= 0 || m.indexOf("Microlensing") >= 0) {
        return "Hubble / OGLE";
    }
    if (s.indexOf("BlackCAT") >= 0 || m.indexOf("X-ray") >= 0) {
        return "BlackCAT";
    }
    if (m.indexOf("GRAVITY") >= 0 || s.indexOf("GRAVITY") >= 0) {
        return "VLTI / GRAVITY";
    }
    return m.length > 18 ? m.slice(0, 17) + "…" : (m || "–");
}

function isMerger(rec) {
    if (!rec) return false;
    return rec.type === "merger" || (rec.catalog !== undefined && rec.catalog !== null);
}

function _fmtNum(n, decimals) {
    var fixed = decimals > 0 ? n.toFixed(decimals) : String(Math.round(n));
    var parts = fixed.split(".");
    parts[0] = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",");
    return parts.length > 1 ? parts[0] + "." + parts[1] : parts[0];
}

function formatDistanceUncertainty(rec) {
    if (!rec || rec.distance_uncertainty_ly === null || rec.distance_uncertainty_ly === undefined) return "";
    var u = Number(rec.distance_uncertainty_ly);
    if (!isFinite(u) || u <= 0) return "";
    if (rec.distance_ly >= 1000000 || u >= 1000000) {
        var mly = u / 1000000;
        var dec = mly < 1 ? 2 : (mly < 10 ? 1 : 0);
        return "±" + _fmtNum(mly, dec) + " Mly";
    }
    return "±" + _fmtNum(u, u < 10 ? 1 : 0) + " ly";
}

function formatMassUncertainty(rec) {
    if (!rec || rec.mass_uncertainty === null || rec.mass_uncertainty === undefined) return "";
    var u = Number(rec.mass_uncertainty);
    if (!isFinite(u) || u <= 0) return "";
    if (u >= 1e9) return "±" + (u / 1e9).toFixed(1) + " billion M☉";
    if (u >= 1e6) return "±" + (u / 1e6).toFixed(1) + " million M☉";
    if (u >= 1000) return "±" + _fmtNum(u, 0) + " M☉";
    return "±" + u.toFixed(u < 1 ? 2 : 1) + " M☉";
}

// Excel-style column sorter: missing values (null/undefined/""/"–"/NaN) ALWAYS sort to bottom.
function _sortValue(rec, key) {
    if (!rec) return null;
    if (key === "found_by") {
        var fb = shortFoundBy(rec);
        return fb === "–" ? null : fb.toLowerCase();
    }
    var v = rec[key];
    if (v === null || v === undefined || v === "" || v === "–") return null;
    if (typeof v === "number") return isFinite(v) ? v : null;
    return String(v).toLowerCase();
}

function sortRecords(rows, sortKey, sortAsc) {
    if (!rows || !rows.length) return [];
    var copy = rows.slice(0);
    copy.sort(function(a, b) {
        var va = _sortValue(a, sortKey);
        var vb = _sortValue(b, sortKey);
        var aMiss = (va === null);
        var bMiss = (vb === null);
        if (aMiss && bMiss) return String(a.id).localeCompare(String(b.id));
        if (aMiss) return 1;    // missing always at bottom
        if (bMiss) return -1;   // missing always at bottom
        var cmp = 0;
        if (typeof va === "number" && typeof vb === "number") {
            cmp = va < vb ? -1 : (va > vb ? 1 : 0);
        } else {
            cmp = String(va).localeCompare(String(vb));
        }
        if (cmp !== 0) return sortAsc ? cmp : -cmp;
        return String(a.id).localeCompare(String(b.id));
    });
    return copy;
}

// Top-down galactocentric projection with pan offset:
// Sgr A* (0, 0) -> (cx + panX, cy + panY)
// Sun (-R0, 0)  -> (cx + panX, cy + panY + R0 * scale)  [toward bottom of map]
function projectGalactic(x_ly, y_ly, cx, cy, scale, rotRad) {
    var sx = y_ly;
    var sy = -x_ly;
    if (rotRad && Math.abs(rotRad) > 1e-6) {
        var c = Math.cos(rotRad), s = Math.sin(rotRad);
        var rx = sx * c - sy * s;
        var ry = sx * s + sy * c;
        sx = rx; sy = ry;
    }
    return {
        x: cx + sx * scale,
        y: cy + sy * scale
    };
}

// Schematic logarithmic spiral arm points in galactocentric light-years (decorative only).
function spiralArmPoints(armIndex, totalArms, rMin, rMax, steps) {
    var pts = [];
    var baseAngle = (armIndex / totalArms) * 2 * Math.PI + 0.35;
    var b = 0.24;
    var thetaMax = Math.log(rMax / rMin) / b;
    for (var i = 0; i <= steps; i++) {
        var t = (i / steps) * thetaMax;
        var r = rMin * Math.exp(b * t);
        var ang = baseAngle + t;
        pts.push({ x: r * Math.cos(ang), y: r * Math.sin(ang) });
    }
    return pts;
}

// Deterministic decorative schematic starlight dust dots along spiral arms (visual galaxy texture, no data claim).
function spiralDustDots(totalArms) {
    var out = [];
    var b = 0.24;
    var rMin = 7500, rMax = 45000;
    var thetaMax = Math.log(rMax / rMin) / b;
    for (var a = 0; a < totalArms; a++) {
        var baseAngle = (a / totalArms) * 2 * Math.PI + 0.35;
        for (var i = 1; i <= 16; i++) {
            var frac = i / 17.0;
            var t = frac * thetaMax;
            var r = rMin * Math.exp(b * t);
            // Deterministic slight scatter around arm curve
            var jitter = Math.sin(a * 19.7 + i * 7.3) * 0.14;
            var rJit = r * (1.0 + Math.cos(a * 11.3 + i * 5.9) * 0.06);
            var ang = baseAngle + t + jitter;
            out.push({
                x: rJit * Math.cos(ang),
                y: rJit * Math.sin(ang),
                sz: (i % 3 === 0) ? 2.0 : 1.3,
                op: (a % 2 === 0 ? 0.22 : 0.14) * (1.0 - 0.35 * frac)
            });
        }
    }
    return out;
}

// Normalized log10 bar fraction [0.08, 1.0] for Page 3 supermassive horizon diameters.
function logHorizonFraction(km, minKm, maxKm) {
    if (!km || km <= 0 || !minKm || !maxKm || maxKm <= minKm) return 0;
    var lo = Math.log(minKm) / Math.LN10;
    var hi = Math.log(maxKm) / Math.LN10;
    var v = Math.log(km) / Math.LN10;
    var f = (v - lo) / (hi - lo);
    if (f < 0) f = 0;
    if (f > 1) f = 1;
    return 0.08 + 0.92 * f;
}

// Compact table form of large values: "4.3 million M☉" -> "4.3M M☉", "2.5 billion M☉" -> "2.5B M☉".
// Display-only abbreviation; the detail card and Page 3 keep the full wording.
function compactBig(s) {
    if (s === null || s === undefined || s === "") return "\u2013";
    return String(s).replace(/\s*million\b/g, "M").replace(/\s*billion\b/g, "B");
}

// Page 3 table: drop a trailing parenthetical catalog id ("Messier 81 (NGC 3031)" -> "Messier 81").
// The detail card keeps the full host designation.
function shortHost(h) {
    if (!h) return "\u2013";
    var s = String(h).replace(/\s*\([^)]*\)\s*$/, "");
    return s.length ? s : String(h);
}

// Pages 1 & 4 constellation column: full name when it fits the column, IAU-style short form otherwise.
function constellationLabel(c, colWidth, fontPx) {
    if (!c) return "\u2013";
    var full = String(c);
    var est = full.length * fontPx * 0.62 + 10;   // monospace advance estimate + left padding
    return est <= colWidth ? full : shortConstellation(c);
}
