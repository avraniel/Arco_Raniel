pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Singleton {
    id: shared
    property int audioUsers: 0
    property int metricUsers: 0
    property int weatherUsers: 0
    property var levels: []
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying)
        ?? players.find(p => p.trackTitle) ?? players.find(p => p.canTogglePlaying)
        ?? players[0] ?? null
    property var metrics: ({})
    property var forecast: ({})
    Process {
        running: shared.metricUsers > 0
        command: ["python3", decodeURIComponent(Qt.resolvedUrl("metrics.py").toString().replace(/^file:\/\//, ""))]
        stdout: SplitParser { onRead: line => shared.metrics = JSON.parse(line) }
    }
    Process {
        running: shared.audioUsers > 0
        command: ["cava", "-p", decodeURIComponent(Qt.resolvedUrl("cava.conf").toString().replace(/^file:\/\//, ""))]
        stdout: SplitParser {
            onRead: line => {
                const bars = line.trim().split(";")
                if (bars.length >= 48) shared.levels = bars.slice(0, 48).map(v => Math.max(0, Math.min(100, Number(v) || 0)))
            }
        }
        onExited: shared.levels = []
    }
    property string city: "Boulogne-Billancourt"
    property string coordinates: "latitude=48.835&longitude=2.241"
    property string reading: "Loading…"
    property double retryAt: 0
    function update() {
        if (weatherUsers > 0 && !request.running && Date.now() >= retryAt) {
            retryAt = Date.now() + 300000
            request.running = true
        }
    }
    onWeatherUsersChanged: update()
    Timer { running: shared.weatherUsers > 0; repeat: true; interval: 60000; onTriggered: shared.update() }
    Process {
        id: request
        command: ["curl", "-fsS", "--max-time", "8", "https://api.open-meteo.com/v1/forecast?" + shared.coordinates + "&current=temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,weather_code,wind_speed_10m,uv_index&hourly=temperature_2m,precipitation_probability,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max&forecast_days=5&timezone=auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const payload = JSON.parse(text)
                    const data = payload.current
                    const code = data.weather_code
                    if (!Number.isFinite(data.temperature_2m)) throw Error("No temperature")
                    const sky = code === 0 ? "Clear" : code <= 2 ? "Partly cloudy" : code === 3 ? "Cloudy"
                        : code <= 48 ? "Fog" : code <= 57 ? "Drizzle" : code <= 67 ? "Rain"
                        : code <= 77 ? "Snow" : code <= 82 ? "Showers" : code <= 86 ? "Snow" : "Storm"
                    shared.reading = Math.round(data.temperature_2m) + "°C   " + sky
                    const hour = payload.hourly || {}
                    const day = payload.daily || {}
                    shared.forecast = {
                        temperature: Math.round(data.temperature_2m), feels: Math.round(data.apparent_temperature ?? data.temperature_2m),
                        code, sky, humidity: data.relative_humidity_2m, wind: data.wind_speed_10m,
                        rain: data.precipitation, uv: data.uv_index,
                        sunrise: day.sunrise?.[0] || "", sunset: day.sunset?.[0] || "",
                        hourly: (hour.time || []).slice(0, 8).map((time, i) => ({
                            time: time.slice(11, 16), temperature: Math.round(hour.temperature_2m[i]),
                            code: hour.weather_code[i], rain: hour.precipitation_probability?.[i] ?? 0
                        })),
                        days: (day.time || []).map((date, i) => ({
                            date, code: day.weather_code[i], high: Math.round(day.temperature_2m_max[i]),
                            low: Math.round(day.temperature_2m_min[i]), sunrise: day.sunrise[i], sunset: day.sunset[i]
                        }))
                    }
                    shared.retryAt = Date.now() + 900000
                } catch (error) { shared.reading = "Weather unavailable" }
            }
        }
    }
}
