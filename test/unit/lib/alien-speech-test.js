import { module, test } from "qunit";
import { GLYPHS, somethingToSay } from "../../../discourse/lib/alien-speech";

module("Unit | Lib | alien-speech", function () {
  test("says something else each time, in letters it has", function (assert) {
    for (const aboard of [true, false]) {
      let last;
      let repeated = false;
      let unknown = false;
      for (let i = 0; i < 50; i++) {
        const phrase = somethingToSay(aboard, last);
        repeated ||= phrase === last;
        unknown ||= phrase.some((letter) => letter !== null && !GLYPHS[letter]);
        last = phrase;
      }

      assert.false(repeated, `never repeats itself (aboard: ${aboard})`);
      assert.false(unknown, `uses only its alphabet (aboard: ${aboard})`);
    }
  });
});
