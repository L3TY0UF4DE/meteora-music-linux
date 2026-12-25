.pragma library
var accent = "#A361FC"
var accentBright = "#CAA3FF"
var cyan = "#59D1FF"
var pink = "#FF6BBF"
var text = "#FFFFFF"
var textSecondary = "#A49AB8"
var textTertiary = "#7A708D"
var surface = "#1B1629"
var surfaceStrong = "#211A36"
var hairline = "#1EFFFFFF"

function fmt(seconds) {
    var total = Math.max(0, Math.round(seconds || 0))
    var hours = Math.floor(total / 3600)
    var minutes = Math.floor((total % 3600) / 60)
    var secs = total % 60
    var ss = secs < 10 ? "0" + secs : "" + secs
    if (hours > 0) return hours + ":" + (minutes < 10 ? "0" + minutes : minutes) + ":" + ss
    return minutes + ":" + ss
}

function greeting() {
    var h = new Date().getHours()
    if (h >= 5 && h < 12) return "Good morning"
    if (h >= 12 && h < 17) return "Good afternoon"
    return "Good evening"
}
