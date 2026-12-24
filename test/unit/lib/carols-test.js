import { module, test } from "qunit";
import { CAROLS } from "../../../discourse/lib/carols";

module("Unit | Lib | carols", function () {
  test("each tune keeps to its bars", function (assert) {
    for (const { notes, bars, length } of CAROLS) {
      const last = notes.at(-1);
      const rest = length - (last.at + last.length);
      const bar = bars[0].length;
      const inLast = rest > -0.001 && rest < bar;
      assert.true(inLast, "ends in its last bar");

      const parts = [...notes, ...bars];
      const stray = parts.filter(({ at }) => at < 0 || at >= length);
      assert.deepEqual(stray, [], "has nothing past its end");

      const far = notes.filter(({ pitch }) => pitch < 200 || pitch > 800);
      assert.deepEqual(far, [], "stays within a voice's reach");
    }
  });
});
