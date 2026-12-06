import QtQuick
import QtTest
import "../../src/services/clipboard/ClipboardParser.js" as ClipboardParser

TestCase {
    name: "ClipboardParser"

    function test_parsesCliphistLines() {
        const entries = ClipboardParser.parseList("42\tHello world\n41\tSecond entry\n");

        compare(entries.length, 2);
        compare(entries[0].id, "42");
        compare(entries[0].preview, "Hello world");
        compare(entries[0].rawLine, "42\tHello world");
        compare(entries[1].id, "41");
    }

    function test_preservesWhitespaceInPreview() {
        const entries = ClipboardParser.parseList("7\t  leading and trailing  \n");

        compare(entries.length, 1);
        compare(entries[0].preview, "  leading and trailing  ");
    }

    function test_ignoresMalformedLines() {
        const entries = ClipboardParser.parseList("not an entry\n\tmissing id\n8\tvalid");

        compare(entries.length, 1);
        compare(entries[0].id, "8");
    }

    function test_marksTextEntries() {
        const entries = ClipboardParser.parseList("9\tJust some text");

        compare(entries[0].kind, "text");
        compare(entries[0].mediaFormat, "");
        compare(entries[0].mediaWidth, 0);
    }

    function test_detectsImageEntries() {
        const entries = ClipboardParser.parseList("6537\t[[ binary data 6 KiB png 200x35 ]]");

        compare(entries.length, 1);
        compare(entries[0].kind, "image");
        compare(entries[0].mediaFormat, "png");
        compare(entries[0].mediaSize, "6 KiB");
        compare(entries[0].mediaWidth, 200);
        compare(entries[0].mediaHeight, 35);
        // The raw preview is kept so search still matches type information.
        compare(entries[0].preview, "[[ binary data 6 KiB png 200x35 ]]");
    }

    function test_normalizesJpegAndMarksUnknownBinary() {
        const entries = ClipboardParser.parseList("5\t[[ binary data 178 KiB jpg 690x458 ]]\n"
            + "4\t[[ binary data 2 KiB pdf 0x0 ]]\n"
            + "3\t[[ binary data 1 KiB octet-stream 0x0 ]]");

        compare(entries[0].kind, "image");
        compare(entries[0].mediaFormat, "jpeg");
        compare(entries[1].kind, "binary");
        compare(entries[1].mediaFormat, "pdf");
        compare(entries[2].kind, "binary");
    }
}
