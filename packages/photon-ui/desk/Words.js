// Small wording helpers for the desktop widgets: dates as a sentence, ISO
// weeks, sizes and rates, durations. Plain functions, no QML types.
.pragma library

const ORD = ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth",
    "eleventh", "twelfth", "thirteenth", "fourteenth", "fifteenth", "sixteenth", "seventeenth", "eighteenth",
    "nineteenth", "twentieth", "twenty-first", "twenty-second", "twenty-third", "twenty-fourth", "twenty-fifth",
    "twenty-sixth", "twenty-seventh", "twenty-eighth", "twenty-ninth", "thirtieth", "thirty-first"]
const DAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
const MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September",
    "October", "November", "December"]

// "Friday, the fourth of December."
function sentence(d) {
    return DAYS[d.getDay()] + ", the " + ORD[d.getDate()] + " of " + MONTHS[d.getMonth()] + "."
}

function pad(n, w) { let s = String(n); while (s.length < (w || 2)) s = "0" + s; return s }

function isoDate(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) }

// ISO 8601 week number
function week(d) {
    const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
    const day = t.getUTCDay() || 7
    t.setUTCDate(t.getUTCDate() + 4 - day)
    const y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1))
    return Math.ceil(((t - y0) / 86400000 + 1) / 7)
}

function dayOfYear(d) {
    return Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate()) - new Date(d.getFullYear(), 0, 1)) / 86400000) + 1
}

// 12.1 GB, 693 GB, 1.8 TB (decimal for disks, binary steps for memory)
function size(bytes, binary) {
    const k = binary ? 1024 : 1000
    const u = ["B", "KB", "MB", "GB", "TB", "PB"]
    let i = 0, v = Math.max(0, bytes || 0)
    while (v >= k && i < u.length - 1) { v /= k; i++ }
    return (v >= 100 || i === 0 ? Math.round(v) : v.toFixed(1)) + " " + u[i]
}
function rate(bytes) { return size(bytes, true) + "/s" }

// 2D 4H, 3H 12M, 14M
function uptime(sec) {
    sec = Math.max(0, Math.floor(sec || 0))
    const d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60)
    return d > 0 ? d + "D " + h + "H" : h > 0 ? h + "H " + m + "M" : m + "M"
}

// 1:47, 1:02:13
function clock(ms) {
    const t = Math.max(0, Math.floor((ms || 0) / 1000))
    const h = Math.floor(t / 3600), m = Math.floor(t % 3600 / 60), s = t % 60
    return h > 0 ? h + ":" + pad(m) + ":" + pad(s) : m + ":" + pad(s)
}

// UTC+01, UTC−05:30
function utcOffset(d) {
    const o = -d.getTimezoneOffset(), a = Math.abs(o)
    return "UTC" + (o < 0 ? "−" : "+") + pad(Math.floor(a / 60)) + (a % 60 ? ":" + pad(a % 60) : "")
}
