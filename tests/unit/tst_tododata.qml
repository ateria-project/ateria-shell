import QtQuick
import QtTest
import "../../src/services/todo/TodoData.js" as TodoData

TestCase {
    name: "TodoData"

    function test_empty_file_is_not_corrupt() {
        const result = TodoData.parse("");
        compare(result.items.length, 0);
        compare(result.corrupt, false);
    }

    function test_entries_are_normalized() {
        const result = TodoData.parse(JSON.stringify([
            { content: "  buy milk  ", done: true },
            { content: "walk", done: "yes" }
        ]));
        compare(result.corrupt, false);
        compare(result.items.length, 2);
        compare(result.items[0].content, "buy milk");
        compare(result.items[0].done, true);
        // Only a real boolean true counts as done.
        compare(result.items[1].done, false);
    }

    function test_entries_without_content_are_dropped() {
        const result = TodoData.parse(JSON.stringify([
            { content: "", done: false },
            { done: true },
            { content: "keep" }
        ]));
        compare(result.items.length, 1);
        compare(result.items[0].content, "keep");
    }

    function test_legacy_array_and_versioned_object_both_parse() {
        const legacy = TodoData.parse(JSON.stringify([{ content: "a", done: false }]));
        compare(legacy.items.length, 1);

        const versioned = TodoData.parse(JSON.stringify({ version: 1, tasks: [{ content: "b", done: true }] }));
        compare(versioned.items.length, 1);
        compare(versioned.items[0].done, true);
    }

    function test_corrupt_json_is_reported() {
        const result = TodoData.parse("[]]");
        compare(result.corrupt, true);
        compare(result.items.length, 0);
    }

    function test_serialize_round_trips() {
        const list = [{ content: "one", done: false }, { content: "two", done: true }];
        const result = TodoData.parse(TodoData.serialize(list));
        compare(result.corrupt, false);
        compare(result.items.length, 2);
        compare(result.items[1].content, "two");
        compare(result.items[1].done, true);
    }
}
