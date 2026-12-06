.pragma library

const DATE_PATTERN = /^(\d{4})-(\d{2})-(\d{2})$/;

function pad(value) {
    return value < 10 ? "0" + String(value) : String(value);
}

function dateKey(year, month, day) {
    return String(year) + "-" + pad(month + 1) + "-" + pad(day);
}

function countryFromLocale(value) {
    const locale = String(value ?? "").trim().replace(/_/g, "-");
    const match = /^[A-Za-z]{2,3}-([A-Za-z]{2})(?:-|$)/.exec(locale);
    return match ? match[1].toUpperCase() : "";
}

function normalize(payload, countryCode, year, includeBankHolidays) {
    const country = String(countryCode ?? "").trim().toUpperCase();
    const expectedYear = Number(year);
    const holidays = [];
    const seen = {};

    for (const item of payload ?? []) {
        if (!item)
            continue;

        // v4 uses nationalHoliday/holidayTypes; v3 uses global/types.
        const national = item.nationalHoliday === true || item.global === true;
        if (!national)
            continue;

        const date = String(item.date ?? "").trim();
        const match = DATE_PATTERN.exec(date);
        if (!match)
            continue;

        const itemYear = Number(match[1]);
        const month = Number(match[2]) - 1;
        const day = Number(match[3]);
        if (itemYear !== expectedYear || month < 0 || month > 11 || day < 1 || day > 31)
            continue;

        const typeSource = Array.isArray(item.holidayTypes)
            ? item.holidayTypes
            : (Array.isArray(item.types) ? item.types : []);
        const types = typeSource.map(value => String(value));
        const isPublic = types.includes("Public");
        const isBank = types.includes("Bank");
        if (!isPublic && !(includeBankHolidays && isBank))
            continue;

        const name = String(item.name ?? "").trim();
        if (name.length === 0)
            continue;

        const key = date + "\u001f" + name;
        if (seen[key]) {
            for (const type of types) {
                if (!seen[key].types.includes(type))
                    seen[key].types.push(type);
            }
            continue;
        }

        const holiday = {
            "date": date,
            "dateKey": date,
            "year": itemYear,
            "month": month,
            "day": day,
            "name": name,
            "types": types,
            "countryCode": String(item.countryCode ?? country).toUpperCase()
        };
        seen[key] = holiday;
        holidays.push(holiday);
    }

    holidays.sort((left, right) => {
        if (left.date !== right.date)
            return left.date < right.date ? -1 : 1;
        return left.name.localeCompare(right.name);
    });
    return holidays;
}

function groupByDate(holidays) {
    const result = {};
    for (const holiday of holidays ?? []) {
        const key = String(holiday.dateKey ?? holiday.date ?? "");
        if (key.length === 0)
            continue;
        if (!result[key])
            result[key] = [];
        result[key].push(holiday);
    }
    return result;
}

function forMonth(holidays, year, month) {
    const expectedYear = Number(year);
    const expectedMonth = Number(month);
    return (holidays ?? []).filter(holiday => {
        return Number(holiday.year) === expectedYear && Number(holiday.month) === expectedMonth;
    });
}
