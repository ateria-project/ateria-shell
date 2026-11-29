.pragma library

const scenes = {
    "01": {
        sky: "#d4f1ff",
        icon: "clear_day.svg",
        kind: "clear",
        variants: [
            "01-hillside.webp",
            "01-lakebeach.webp",
            "01-creek.webp",
        ],
    },
    "02": {
        sky: "#d8f0fc",
        icon: "partly_cloudy_day.svg",
        kind: "partly",
        variants: [
            "02-hillside.webp",
            "02-lakebeach.webp",
            "02-creek.webp",
        ],
    },
    "03": {
        sky: "#e6f3fa",
        icon: "partly_cloudy_day.svg",
        kind: "partly",
        variants: [
            "03-hillside.webp",
            "03-lakebeach.webp",
            "03-sculpturegarden.webp",
        ],
    },
    "04": {
        sky: "#b7c9d3",
        icon: "mostly_cloudy_day.svg",
        kind: "cloudy",
        variants: [
            "04-lakebeach.webp",
            "04-sculpturegarden.webp",
        ],
    },
    "05": {
        sky: "#0b2a4a",
        icon: "clear_night.svg",
        kind: "clear",
        variants: [
            "05-hillside.webp",
            "05-mushroomhouse.webp",
            "05-urbancitypark.webp",
        ],
    },
    "06": {
        sky: "#0b2a4a",
        icon: "mostly_clear_night.svg",
        kind: "partly",
        variants: [
            "06-hillside.webp",
            "06-mushroomhouse.webp",
        ],
    },
    "07": {
        sky: "#142d4a",
        icon: "partly_cloudy_night.svg",
        kind: "partly",
        variants: [
            "07-hillside.webp",
            "07-mushroomhouse.webp",
            "07-streetsidecafe-generic.webp",
        ],
    },
    "08": {
        sky: "#142d4a",
        icon: "mostly_cloudy_night.svg",
        kind: "cloudy",
        variants: [
            "08-hillside.webp",
            "08-mushroomhouse.webp",
            "08-streetsidecafe-generic.webp",
        ],
    },
    "09": {
        sky: "#b5b6b6",
        icon: "cloudy.svg",
        kind: "cloudy",
        variants: [
            "09-hillside.webp",
            "09-lakebeach.webp",
            "09-sculpturegarden.webp",
        ],
    },
    "10": {
        sky: "#b4b5b5",
        nightSky: "#0b2033",
        icon: "drizzle.svg",
        kind: "drizzle",
        variants: [
            "10-urbancitypark.webp",
            "10-trainstation.webp",
            "10-sculpturegarden.webp",
        ],
        night: [
            "10-night-hillside.webp",
            "10-night-trainstation.webp",
        ],
    },
    "11": {
        sky: "#b5b6b6",
        nightSky: "#0b2033",
        icon: "showers_rain.svg",
        kind: "rain",
        variants: [
            "11-hillside.webp",
            "11-trainstation.webp",
            "11-urbancitypark.webp",
        ],
        night: [
            "11-night-mushroomhouse.webp",
            "11-night-trainstation.webp",
            "11-night-streetsidecafe-generic.webp",
        ],
    },
    "12": {
        sky: "#b5b6b6",
        nightSky: "#0b2033",
        icon: "heavy_rain.svg",
        kind: "rain",
        variants: [
            "12-hillside.webp",
            "12-trainstation.webp",
            "12-creek.webp",
        ],
        night: [
            "12-night-mushroomhouse.webp",
            "12-night-trainstation.webp",
        ],
    },
    "13": {
        sky: "#eef4f8",
        nightSky: "#101d2c",
        icon: "flurries.svg",
        kind: "snow",
        variants: [
            "13-hillside.webp",
            "13-mushroomhouse.webp",
            "13-streetsidecafe-generic.webp",
        ],
        night: [
            "13-night-mushroomhouse.webp",
            "13-night-hillside.webp",
        ],
    },
    "15": {
        sky: "#e8eef2",
        nightSky: "#101d2c",
        icon: "snow_showers_snow.svg",
        kind: "snow",
        variants: [
            "15-hillside.webp",
            "15-mushroomhouse.webp",
            "15-streetsidecafe-generic.webp",
        ],
        night: [
            "15-night-mushroomhouse.webp",
            "15-night-hillside.webp",
        ],
    },
    "16": {
        sky: "#eef4f8",
        nightSky: "#101d2c",
        icon: "blowing_snow.svg",
        kind: "snow",
        variants: [
            "16-hillside.webp",
            "16-urbancitypark.webp",
            "16-trainstation.webp",
        ],
        night: [
            "16-night-mushroomhouse.webp",
            "16-night-trainstation.webp",
        ],
    },
    "17": {
        sky: "#e8eef2",
        nightSky: "#101d2c",
        icon: "heavy_snow.svg",
        kind: "snow",
        variants: [
            "17-creek.webp",
            "17-mushroomhouse.webp",
            "17-urbancitypark.webp",
        ],
        night: [
            "17-night-mushroomhouse.webp",
            "17-night-trainstation.webp",
        ],
    },
    "19": {
        sky: "#a2c3d3",
        nightSky: "#16202c",
        icon: "mixed_rain_hail_sleet.svg",
        kind: "sleet",
        variants: [
            "19-walkableurbanstreet.webp",
            "19-urbancitypark.webp",
        ],
        night: [
            "19-night-streetsidecafe-generic.webp",
            "19-night-mushroomhouse.webp",
        ],
    },
    "20": {
        sky: "#c9d3d8",
        nightSky: "#16202c",
        icon: "wintry_mix_rain_snow.svg",
        kind: "sleet",
        variants: [
            "20-urbancitypark.webp",
            "20-mushroomhouse.webp",
        ],
        night: [
            "20-night-streetsidecafe-generic.webp",
            "20-night-mushroomhouse.webp",
        ],
    },
    "22": {
        sky: "#2e3442",
        nightSky: "#1a1f2b",
        icon: "isolated_tstorms.svg",
        kind: "storm",
        variants: [
            "22-mushroomhouse.webp",
            "22-streetsidecafe-generic.webp",
            "22-walkableurbanstreet.webp",
        ],
        night: [
            "22-night-mushroomhouse.webp",
            "22-night-streetsidecafe-generic.webp",
        ],
    },
    "24": {
        sky: "#2a2f3d",
        nightSky: "#1a1f2b",
        icon: "strong_tstorms.svg",
        kind: "storm",
        variants: [
            "24-mushroomhouse.webp",
            "24-walkableurbanstreet.webp",
        ],
        night: [
            "24-night-mushroomhouse.webp",
            "24-night-streetsidecafe-generic.webp",
        ],
    },
    "25": {
        sky: "#bcc1bd",
        icon: "windy_breezy.svg",
        kind: "wind",
        variants: [
            "25-lakebeach.webp",
            "25-creek.webp",
            "25-urbancitypark.webp",
        ],
    },
    "26": {
        sky: "#c6c3ca",
        nightSky: "#1c1a1c",
        icon: "haze_fog_dust_smoke.svg",
        kind: "fog",
        variants: [
            "26-mushroomhouse.webp",
            "26-streetsidecafe-generic.webp",
            "26-urbancitypark.webp",
        ],
        night: [
            "26-night-hillside.webp",
            "26-night-mushroomhouse.webp",
        ],
    },
};

function typeFor(code, isDay) {
    if (code === 0) return isDay ? "01" : "05";
    if (code === 1) return isDay ? "02" : "06";
    if (code === 2) return isDay ? "03" : "07";
    if (code === 3) return isDay ? "04" : "08";
    if (code === 45 || code === 48) return "26";
    if (code >= 51 && code <= 57) return "10";
    if (code === 61 || code === 63) return "11";
    if (code === 65) return "12";
    if (code === 66 || code === 67) return "19";
    if (code === 71 || code === 77) return "13";
    if (code === 73) return "15";
    if (code === 75) return "17";
    if (code === 80 || code === 81) return "11";
    if (code === 82) return "12";
    if (code === 85) return "15";
    if (code === 86) return "16";
    if (code === 95) return "22";
    if (code === 96 || code === 99) return "24";
    return "09";
}

function iconFor(code, isDay) {
    return (scenes[typeFor(code, isDay)] ?? scenes["09"]).icon;
}

function infoFor(code, isDay, variant) {
    const scene = scenes[typeFor(code, isDay)] ?? scenes["09"];
    const nightList = !isDay && scene.night ? scene.night : null;
    const list = nightList ?? scene.variants;
    const file = list[Math.abs(variant) % list.length];
    return { file, icon: scene.icon, kind: scene.kind, sky: nightList ? scene.nightSky : scene.sky };
}
