import { describe, expect, it } from '@ohos/hypium';
import {
  CLUES, EVENTS, Progress, accept, choose, clueIds, conclude, decode, encode, fresh, investigate, missing,
  verdictHint, visit
} from '../../../main/ets/case/Story';

// 用固定的现场操作序列代替手势。每一步仍经过页面使用的换地点和调查函数。
function walk(ids: number[]): Progress {
  let state = accept(fresh());
  for (const id of ids) {
    state = visit(state, EVENTS[id].room);
    state = investigate(state, id);
  }
  return state;
}

function early(): Progress {
  return walk([0, 2, 8]);
}

function complete(): Progress {
  return walk([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);
}

export default function storyTest(): void {
  describe('MinuteSevenStory', () => {
    it('S01_accept_is_required_and_cannot_reset_progress', 0, () => {
      const letter = fresh();
      expect(() => visit(letter, 1)).assertThrowError('请先接受调查');
      expect(() => investigate(letter, 0)).assertThrowError('请先接受调查');
      expect(() => choose(letter, 1)).assertThrowError('请先接受调查');
      const active = accept(letter);
      expect(letter.started).assertFalse();
      expect(active.started).assertTrue();
      expect(() => accept(active)).assertThrowError('已经接受调查');
    });

    it('S02_all_rooms_allow_independent_first_investigation', 0, () => {
      const state = walk([8, 4, 0]);
      expect(state.done).assertDeepEquals([8, 4, 0]);
      expect(clueIds(state)).assertDeepEquals([0, 5]);
      expect(missing(state, 1)).assertEqual('');
      expect(missing(visit(state, 1), 5)).assertEqual('');
      expect(missing(visit(state, 2), 9)).assertEqual('');
    });

    it('S03_wrong_room_and_nonexistent_targets_are_rejected', 0, () => {
      const state = accept(fresh());
      expect(() => investigate(state, 8)).assertThrowError('请前往播控室');
      expect(() => visit(state, 3)).assertThrowError('地点不存在');
      expect(() => visit(state, -1)).assertThrowError('地点不存在');
      expect(() => investigate(state, 12)).assertThrowError('调查节点不存在');
      expect(() => investigate(state, 0.5)).assertThrowError('调查节点不存在');
      expect(state.done.length).assertEqual(0);
    });

    it('S04_interview_and_export_require_the_right_predecessors', 0, () => {
      const state = accept(fresh());
      expect(() => investigate(state, 1)).assertThrowError('读采访提纲');
      const wave = walk([0, 2]);
      expect(missing(wave, 3)).assertContain('询问主持人');
      expect(() => investigate(wave, 3)).assertThrowError('询问主持人');
      const ready = investigate(wave, 1);
      expect(clueIds(investigate(ready, 3))).assertDeepEquals([0, 1, 2]);
    });

    it('S05_review_never_duplicates_a_node_or_card', 0, () => {
      const once = walk([0]);
      const twice = investigate(once, 0);
      expect(twice.done).assertDeepEquals([0]);
      expect(clueIds(twice)).assertDeepEquals([0]);
      twice.done.push(2);
      expect(once.done).assertDeepEquals([0]);
    });

    it('S06_queue_requires_both_the_catalog_and_operator', 0, () => {
      const operator = walk([8, 9]);
      expect(missing(operator, 10)).assertContain('资料室');
      expect(() => investigate(operator, 10)).assertThrowError('比对版本');
      const catalog = visit(walk([0, 1, 2, 3, 4, 5, 6, 7]), 2);
      expect(missing(catalog, 10)).assertContain('询问值班员');
    });

    it('S07_initial_verdict_needs_A_B_F_not_only_a_count', 0, () => {
      const wrongThree = choose(walk([0, 1, 2, 3]), 1);
      expect(clueIds(wrongThree).length).assertEqual(3);
      expect(verdictHint(wrongThree)).assertContain('F 播出时钟');
      expect(() => conclude(wrongThree)).assertThrowError('播出时钟');
      const withoutTape = choose(walk([0, 8]), 1);
      expect(verdictHint(withoutTape)).assertContain('B 母带波形');
      expect(verdictHint(choose(walk([8]), 1))).assertContain('A 采访提纲');
    });

    it('S08_exactly_A_B_F_allows_the_early_correction', 0, () => {
      const state = early();
      expect(clueIds(state)).assertDeepEquals([0, 1, 5]);
      const guess = choose(state, 1);
      expect(verdictHint(guess)).assertEqual('');
      expect(conclude(guess).ending).assertEqual(1);
      expect(guess.ending).assertEqual(0);
      expect(state.choice).assertEqual(0);
    });

    it('S09_unsupported_version_hypothesis_remains_a_draft', 0, () => {
      const guess = choose(early(), 2);
      expect(verdictHint(guess)).assertContain('询问主持人');
      expect(() => conclude(guess)).assertThrowError('推测已保留');
      expect(guess.ending).assertEqual(0);
      expect(guess.choice).assertEqual(2);
      expect(conclude(choose(guess, 1)).ending).assertEqual(1);
    });

    it('S10_last_switch_record_unlocks_the_rebroadcast', 0, () => {
      const almost = choose(walk([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10]), 2);
      expect(clueIds(almost).length).assertEqual(7);
      expect(() => conclude(almost)).assertThrowError('核对切换记录');
      const finalState = investigate(almost, 11);
      expect(verdictHint(finalState)).assertEqual('');
      expect(conclude(finalState).ending).assertEqual(2);
    });

    it('S11_same_complete_evidence_yields_different_endings_by_choice', 0, () => {
      const state = complete();
      expect(EVENTS.length).assertEqual(12);
      expect(CLUES.length).assertEqual(8);
      expect(state.done.length).assertEqual(12);
      expect(clueIds(state)).assertDeepEquals([0, 1, 2, 3, 4, 5, 6, 7]);
      expect(() => conclude(state)).assertThrowError('请先选择');
      expect(() => choose(state, 3)).assertThrowError('请选择');
      expect(conclude(choose(state, 1)).ending).assertEqual(1);
      expect(conclude(choose(state, 2)).ending).assertEqual(2);
      expect(state.ending).assertEqual(0);
    });

    it('S12_cross_room_route_does_not_depend_on_numeric_order', 0, () => {
      const state = walk([8, 9, 11, 4, 0, 5, 6, 2, 1, 3, 7, 10]);
      const restored = decode(encode(state));
      expect(restored.done).assertDeepEquals(state.done);
      expect(conclude(choose(restored, 2)).ending).assertEqual(2);
    });

    it('S13_closed_case_allows_review_but_no_new_facts_or_decisions', 0, () => {
      const closed = conclude(choose(early(), 1));
      const back = visit(closed, 0);
      expect(investigate(back, 2)).assertDeepEquals(back);
      expect(() => investigate(back, 1)).assertThrowError('已经结案');
      expect(() => choose(back, 2)).assertThrowError('已经结案');
      expect(() => conclude(back)).assertThrowError('已经结案');
      expect(closed.room).assertEqual(2);
    });

    it('S14_restore_partial_choice_and_resume_in_the_same_room', 0, () => {
      const progress = choose(walk([4, 0, 5]), 2);
      const loaded = decode(encode(progress));
      expect(loaded).assertDeepEquals(progress);
      expect(loaded.room).assertEqual(1);
      expect(loaded.choice).assertEqual(2);
      expect(clueIds(investigate(loaded, 6))).assertDeepEquals([0, 3]);
      expect(progress.done).assertDeepEquals([4, 0, 5]);
    });

    it('S15_restore_both_endings_and_start_a_clean_case', 0, () => {
      const first = conclude(choose(early(), 1));
      const second = conclude(choose(complete(), 2));
      expect(decode(encode(first))).assertDeepEquals(first);
      expect(decode(encode(second))).assertDeepEquals(second);
      const blank = decode(encode(fresh()));
      expect(blank.started).assertFalse();
      expect(blank.choice).assertEqual(0);
      expect(blank.ending).assertEqual(0);
      expect(clueIds(blank).length).assertEqual(0);
      expect(second.done.length).assertEqual(12);
    });

    it('S16_reject_truncated_unsupported_and_unaccepted_saves', 0, () => {
      expect(() => decode('{')).assertThrowError('无法解析');
      expect(() => decode('null')).assertThrowError('进度字段无效');
      const bad = fresh();
      bad.version = 99;
      expect(() => decode(JSON.stringify(bad))).assertThrowError('存档版本');
      bad.version = 1;
      bad.done = [0];
      expect(() => encode(bad)).assertThrowError('未接案');
    });

    it('S17_reject_duplicate_out_of_range_and_reordered_nodes', 0, () => {
      const bad = early();
      bad.done = [0, 0];
      expect(() => decode(JSON.stringify(bad))).assertThrowError('重复');
      bad.done = [0, 12];
      expect(() => encode(bad)).assertThrowError('调查编号无效');
      bad.done = [2, 0, 8];
      expect(() => decode(JSON.stringify(bad))).assertThrowError('前置调查');
    });

    it('S18_reject_forged_and_inconsistent_endings', 0, () => {
      const bad = choose(early(), 2);
      bad.ending = 2;
      expect(() => decode(JSON.stringify(bad))).assertThrowError('结局与证据或判断不符');
      const conflict = conclude(choose(complete(), 2));
      conflict.choice = 1;
      expect(() => encode(conflict)).assertThrowError('结局与证据或判断不符');
    });
  });
}
