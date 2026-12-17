import { getOwner } from "@ember/owner";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import pretender, { response } from "discourse/tests/helpers/create-pretender";
import { logIn } from "discourse/tests/helpers/qunit-helpers";

module("Unit | Service | dock-boards", function (hooks) {
  setupTest(hooks);

  hooks.beforeEach(function () {
    logIn(this.owner);
    this.dockBoards = getOwner(this).lookup("service:dock-boards");
    this.dockBoards.model = {
      board: { id: 7 },
      columns: [{ id: 2 }],
    };
    this.moves = [];
    pretender.put("/boards/api/boards/7/check-constraint-mismatches", () =>
      response({ constraints_need_fixing: false })
    );
    pretender.post("/boards/api/boards/7/cards", () =>
      response({ card: { id: 50, position: 9 } })
    );
    pretender.put("/boards/api/boards/7/cards/50", (request) => {
      const params = new URLSearchParams(request.requestBody);
      this.moves.push(params.get("card[after_card_id]"));
      return response({ card: { id: 50, position: 2 } });
    });
  });

  test("a topic dropped after a card is moved there", async function (assert) {
    let shown;
    const added = await this.dockBoards.addTopic(80, 2, {
      afterCardId: 12,
      onAdded: (card) => (shown = card),
    });

    assert.true(added, "a card is on its way");
    assert.deepEqual(this.moves, ["12"], "it is moved after the card");
    assert.strictEqual(shown?.position, 2, "the moved card is handed over");
  });

  test("a topic dropped first is moved to the top", async function (assert) {
    await this.dockBoards.addTopic(80, 2, { first: true });

    assert.deepEqual(this.moves, [""], "it is moved before every card");
  });

  test("a topic dropped with no placement stays at the end", async function (assert) {
    const added = await this.dockBoards.addTopic(80, 2);

    assert.true(added, "a card is on its way");
    assert.deepEqual(this.moves, [], "it is not moved");
  });

  test("a column added since the board loaded takes topics", async function (assert) {
    pretender.get("/boards/api/boards/7.json", () =>
      response({ board: { id: 7 }, columns: [{ id: 2 }, { id: 3 }] })
    );

    assert.true(await this.dockBoards.addTopic(80, 3), "a card is on its way");
  });

  test("a column the board lacks adds nothing", async function (assert) {
    pretender.get("/boards/api/boards/7.json", () =>
      response({ board: { id: 7 }, columns: [{ id: 2 }] })
    );

    assert.false(
      await this.dockBoards.addTopic(80, 3),
      "no card is on its way"
    );
  });
});
