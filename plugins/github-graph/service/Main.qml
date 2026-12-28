pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// Asks GitHub, through the user's own sign-in in the gh command, for the
// contributions of the last year. The last answer is kept in stateDir, so the
// graph is there at login and without a network.
Item {
    id: svc

    property var pluginApi

    property string login: ""
    property int total: 0
    // One list per week, Sunday first: { date, count, level 0..4, weekday 0..6 }
    property var weeks: []
    property int today: 0
    property int streak: 0
    // "" | "missing" (no gh) | "signin" | "offline"
    property string problem: ""

    readonly property var levels: ["NONE", "FIRST_QUARTILE", "SECOND_QUARTILE", "THIRD_QUARTILE", "FOURTH_QUARTILE"]

    function take(text) {
        let viewer;
        try {
            viewer = JSON.parse(text).data.viewer;
        } catch (e) {
            return false;
        }
        const calendar = viewer?.contributionsCollection?.contributionCalendar;
        if (!calendar)
            return false;
        const weeks = calendar.weeks.map(week => week.contributionDays.map(day => ({
                        "date": day.date,
                        "count": day.contributionCount,
                        "level": Math.max(0, svc.levels.indexOf(day.contributionLevel)),
                        "weekday": day.weekday
                    })));
        const days = [].concat(...weeks);
        // Today without a contribution yet does not end a streak.
        let at = days.length - 1;
        if (at >= 0 && days[at].count === 0)
            at--;
        let streak = 0;
        while (at >= 0 && days[at].count > 0) {
            streak++;
            at--;
        }
        svc.login = viewer.login;
        svc.total = calendar.totalContributions;
        svc.today = days.length ? days[days.length - 1].count : 0;
        svc.streak = streak;
        svc.weeks = weeks;
        return true;
    }

    function refresh() {
        if (!ask.running)
            ask.running = true;
    }

    FileView {
        id: kept
        path: svc.pluginApi ? svc.pluginApi.stateDir + "/contributions.json" : ""
        printErrors: false
        onLoaded: {
            if (svc.weeks.length === 0)
                svc.take(text());
        }
    }

    Process {
        id: ask
        command: ["gh", "api", "graphql", "-f", "query={viewer{login contributionsCollection{contributionCalendar{totalContributions weeks{contributionDays{date contributionCount contributionLevel weekday}}}}}}"]
        stdout: StdioCollector {
            id: answer
        }
        // gh answers 4 when nobody is signed in
        onExited: code => {
            if (code === 0 && svc.take(answer.text)) {
                svc.problem = "";
                kept.setText(answer.text);
            } else {
                svc.problem = code === 4 ? "signin" : "offline";
            }
            next.interval = svc.problem ? 60000 : 900000;
            next.restart();
        }
        onRunningChanged: {
            // A program that is not there stops without an exit code.
            if (!running && !next.running) {
                svc.problem = "missing";
                next.interval = 60000;
                next.restart();
            }
        }
    }

    Timer {
        id: next
        onTriggered: svc.refresh()
    }

    Component.onCompleted: refresh()
}
