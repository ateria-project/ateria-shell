// Turns a wallpaper file name into a short card caption. Unsplash files are
// photographer-name + an 11 character asset id + "-unsplash"; those pieces are
// noise on a card face.

function displayName(fileName) {
    let name = String(fileName ?? "");
    const dot = name.lastIndexOf(".");
    if (dot > 0)
        name = name.slice(0, dot);

    const words = name.replace(/[-_]+/g, " ").split(/\s+/).filter(word => {
        const lower = word.toLowerCase();
        // Mixed-case tokens in the middle of an Unsplash asset id
        // ("phANr", "CPbYM") survive hyphen splitting and are pure noise.
        if (/[a-z][A-Z]/.test(word))
            return false;
        // Leading hex/asset ids such as "399D133FCF".
        if (word.length >= 8 && /[0-9]/.test(word)
                && (word === word.toUpperCase() || word === word.toLowerCase())
                && /^[A-Fa-f0-9]+$/.test(word))
            return false;
        return lower.length > 0
            && lower !== "unsplash"
            && lower !== "wallpaper"
            && lower !== "wallpapers"
            && !/^[A-Za-z0-9]{11}$/.test(word);
    });

    return words.join(" ");
}
