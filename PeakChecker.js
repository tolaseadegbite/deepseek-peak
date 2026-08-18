// PeakChecker.js

function getDetails() {
    var now = new Date();
    var utcMins = (now.getUTCHours() * 60) + now.getUTCMinutes();
    var utcSecs = (utcMins * 60) + now.getUTCSeconds();

    // UTC Peak Windows (in minutes):
    // Window 1: 01:00 (60m) - 04:00 (240m)
    // Window 2: 06:00 (360m) - 10:00 (600m)
    var isPeak = (utcMins >= 60 && utcMins < 240) || (utcMins >= 360 && utcMins < 600);

    // Determine next transition timestamp (in UTC seconds)
    var nextTransMin = 0;
    if (utcMins < 60) nextTransMin = 60;            // Peak 1 Start
    else if (utcMins < 240) nextTransMin = 240;      // Peak 1 End
    else if (utcMins < 360) nextTransMin = 360;      // Peak 2 Start
    else if (utcMins < 600) nextTransMin = 600;      // Peak 2 End
    else nextTransMin = 1440 + 60;                   // Tomorrow Peak 1 Start

    var diffSecs = (nextTransMin * 60) - utcSecs;
    if (diffSecs < 0) diffSecs += 86400;

    // Countdown formatting (HH:MM:SS)
    var h = Math.floor(diffSecs / 3600);
    var m = Math.floor((diffSecs % 3600) / 60);
    var s = diffSecs % 60;
    var countdown = (h < 10 ? "0" + h : h) + ":" + 
                    (m < 10 ? "0" + m : m) + ":" + 
                    (s < 10 ? "0" + s : s);

    // Target transition time in user's local timezone
    var nextDate = new Date(now.getTime() + (diffSecs * 1000));
    var timeFormatted = nextDate.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', hour12: true });

    // Local timezone offset string (e.g. GMT+1)
    var offsetMins = -now.getTimezoneOffset();
    var tzSign = offsetMins >= 0 ? "+" : "-";
    var tzHours = Math.floor(Math.abs(offsetMins) / 60);
    var tzMins = Math.abs(offsetMins) % 60;
    var tzString = "GMT" + tzSign + tzHours + (tzMins > 0 ? ":" + (tzMins < 10 ? "0" + tzMins : tzMins) : "");

    // Current local day progress (0.0 to 1.0 for timeline pin)
    var localDayProgress = ((now.getHours() * 60) + now.getMinutes()) / 1440.0;

    // Peak windows as local-time day-fraction segments (0.0 to 1.0), shifted
    // from the UTC window minutes by the local timezone offset. A window that
    // crosses local midnight is split into two segments so it renders across
    // the end and start of the timeline.
    function localSegments(utcStart, utcEnd) {
        var offset = -now.getTimezoneOffset();
        var start = (utcStart + offset + 1440) % 1440;
        var end = (utcEnd + offset + 1440) % 1440;
        if (end < start) {
            return [
                { start: start / 1440.0, end: 1.0 },
                { start: 0.0, end: end / 1440.0 }
            ];
        }
        return [{ start: start / 1440.0, end: end / 1440.0 }];
    }

    function formatMinute(min) {
        var hh = Math.floor(min / 60);
        var mm = min % 60;
        return (hh < 10 ? "0" + hh : hh) + ":" + (mm < 10 ? "0" + mm : mm);
    }

    function segmentsLabel(segments) {
        var parts = [];
        for (var i = 0; i < segments.length; i++) {
            var s = segments[i];
            parts.push(formatMinute(Math.round(s.start * 1440)) + "-" + formatMinute(Math.round(s.end * 1440)));
        }
        return parts.join(" & ");
    }

    var peakWindows = localSegments(60, 240).concat(localSegments(360, 600));
    var peakWindowLabel = segmentsLabel(peakWindows) + " " + tzString;

    // Pricing per 1M tokens (USD), input (cache hit / cache miss) + output.
    // Off-peak rates are exactly half of peak rates.
    var pricing = {
        flash: {
            name: "DeepSeek V4 Flash",
            cacheHit:  { offPeak: 0.007, peak: 0.014 },
            cacheMiss: { offPeak: 0.22,  peak: 0.44  },
            output:    { offPeak: 0.66,  peak: 1.32  }
        },
        pro: {
            name: "DeepSeek V4 Pro",
            cacheHit:  { offPeak: 0.022, peak: 0.044 },
            cacheMiss: { offPeak: 0.66,  peak: 1.32  },
            output:    { offPeak: 1.98,  peak: 3.96  }
        }
    };

    return {
        isPeak: isPeak,
        countdown: countdown,
        nextTime: timeFormatted,
        tzString: tzString,
        localDayProgress: localDayProgress,
        peakWindows: peakWindows,
        peakWindowLabel: peakWindowLabel,
        pricing: pricing,
        subtext: isPeak 
            ? "until prices halve at " + timeFormatted + " " + tzString
            : "until 2x peak pricing begins at " + timeFormatted + " " + tzString
    };
}