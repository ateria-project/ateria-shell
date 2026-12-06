import QtQuick
import QtTest
import "../../src/services/distro/DistroInfo.js" as DistroInfo

TestCase {
    name: "DistroInfo"

    function test_parsesQuotedValuesAndComments() {
        const values = DistroInfo.parse([
            "# comment",
            "NAME=\"CachyOS Linux\"",
            "ID=cachyos",
            "ID_LIKE='arch linux'",
            "LOGO=cachyos",
            "ESCAPED=\"a \\\"quoted\\\" value\""
        ].join("\n"));

        compare(values.NAME, "CachyOS Linux");
        compare(values.ID, "cachyos");
        compare(values.ID_LIKE, "arch linux");
        compare(values.LOGO, "cachyos");
        compare(values.ESCAPED, "a \"quoted\" value");
    }

    function test_iconNamesPreferLogoAndDeduplicate() {
        compare(DistroInfo.iconNames({
            "LOGO": "cachyos",
            "ID": "cachyos",
            "ID_LIKE": "arch"
        }), [
            "cachyos",
            "cachyos-logo",
            "distributor-logo-cachyos",
            "arch-logo",
            "distributor-logo-arch",
            "arch",
            "distributor-logo",
            "start-here"
        ]);
    }

    function test_iconNamesAlwaysProvideGenericFallback() {
        compare(DistroInfo.iconNames({}), [
            "distributor-logo",
            "start-here"
        ]);
    }
}
