import QtQuick
import QtTest
import "../../src/services/audio/CavaConfig.js" as CavaConfig

TestCase {
    name: "CavaConfig"

    function test_preset_options_include_balanced() {
        const options = CavaConfig.presetOptions();
        verify(options.length >= 4);
        const ids = options.map(option => option.id);
        verify(ids.indexOf("balanced") !== -1);
        verify(ids.indexOf("wave") !== -1);
    }

    function test_balanced_matches_previous_defaults() {
        const preset = CavaConfig.preset("balanced");
        compare(preset.gravity, 120);
        compare(preset.waves, 0);
        compare(preset.monstercat, 1);
        compare(preset.autosens, 1);
        compare(preset.sensitivity, 100);
        compare(preset.lowerCutoff, 50);
        compare(preset.higherCutoff, 10000);
    }

    function test_build_uses_preset_and_runtime_values() {
        const text = CavaConfig.build("wave", 64, 30);
        verify(text.indexOf("bars = 64") !== -1);
        verify(text.indexOf("framerate = 30") !== -1);
        verify(text.indexOf("waves = 1") !== -1);
        verify(text.indexOf("monstercat = 0") !== -1);
        verify(text.indexOf("gravity = 110") !== -1);
    }

    function test_unknown_preset_falls_back() {
        compare(CavaConfig.preset("missing").label, "Balanced");
    }
}
