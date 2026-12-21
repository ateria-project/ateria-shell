import QtQuick
import QtTest
import "../../src/services/notes/NotesData.js" as NotesData

TestCase {
    name: "NotesData"

    function test_empty_file_is_not_corrupt() {
        let result = NotesData.parse("");
        compare(result.items.length, 0);
        compare(result.corrupt, false);

        result = NotesData.parse(null);
        compare(result.items.length, 0);
        compare(result.corrupt, false);
    }

    function test_legacy_array_is_accepted() {
        const result = NotesData.parse(JSON.stringify([
            { id: "1", content: "first" },
            { id: "2", content: "second" }
        ]));
        compare(result.corrupt, false);
        compare(result.items.length, 2);
        compare(result.items[1].content, "second");
    }

    function test_versioned_object_is_accepted() {
        const result = NotesData.parse(JSON.stringify({
            version: 1,
            notes: [{ id: "1", content: "hello" }]
        }));
        compare(result.corrupt, false);
        compare(result.items.length, 1);
        compare(result.items[0].id, "1");
    }

    function test_corrupt_json_is_reported() {
        const result = NotesData.parse("{not json");
        compare(result.corrupt, true);
        compare(result.items.length, 0);
    }

    function test_non_object_entries_are_dropped() {
        const result = NotesData.parse(JSON.stringify([{ id: "1", content: "ok" }, 7, null, "text"]));
        compare(result.items.length, 1);
        compare(result.items[0].content, "ok");
    }

    function test_serialize_round_trips() {
        const list = [{ id: "a", content: "one" }, { id: "b", content: "two" }];
        const result = NotesData.parse(NotesData.serialize(list));
        compare(result.corrupt, false);
        compare(result.items.length, 2);
        compare(result.items[0].content, "one");
        compare(result.items[1].content, "two");
    }

    function test_serialize_handles_non_lists() {
        const result = NotesData.parse(NotesData.serialize(null));
        compare(result.corrupt, false);
        compare(result.items.length, 0);
    }
}
