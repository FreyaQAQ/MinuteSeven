import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { describe, expect, it } from '@ohos/hypium';
import { Archive, ArchivePort, DamagedSave, openArchive } from '../../../main/ets/case/Archive';
import { Progress, accept, choose, conclude, encode, fresh, investigate, visit } from '../../../main/ets/case/Story';

// 只替代文件端口。模拟 put 先改缓存、flush 随后失败，便于观察失败后的真实可见值。
class MemoryFile implements ArchivePort {
  text: string | undefined = undefined;
  readFails: boolean = false;
  failures: number = 0;
  writes: string[] = [];

  async read(): Promise<string | undefined> {
    if (this.readFails) {
      throw new Error('模拟读取中断');
    }
    return this.text;
  }

  async replace(raw: string | undefined): Promise<void> {
    this.text = raw;
    if (this.failures > 0) {
      this.failures--;
      throw new Error('模拟落盘失败');
    }
    this.writes.push(raw ?? '');
  }
}

function firstClue(): Progress {
  return investigate(accept(fresh()), 0);
}

async function writeError(archive: Archive, progress: Progress): Promise<string> {
  try {
    await archive.save(progress);
    return '';
  } catch (error) {
    return (error as Error).message;
  }
}

export default function archiveTest(context: common.UIAbilityContext): void {
  describe('MinuteSevenArchive', () => {
    it('A01_device_reopens_after_cache_eviction', 0, async () => {
      // 每次只创建和清理唯一的测试文件，绝不读写应用默认进度。
      const name = 'minute_seven_hypium_' + Date.now();
      const writer = await openArchive(context, name);
      try {
        expect(await writer.load()).assertDeepEquals(fresh());
        const before = visit(firstClue(), 1);
        expect(before.done).assertDeepEquals([0]);
        expect(before.room).assertEqual(1);
        await writer.save(before);
        await preferences.removePreferencesFromCache(context, name);
        const reader = await openArchive(context, name);
        const after = await reader.load();
        expect(after).assertDeepEquals(before);
        console.info('[MinuteSeven] cache evicted, room=' + after.room + ' done=' + after.done.length);
      } finally {
        await preferences.deletePreferences(context, name);
      }
    });

    it('A02_corrupt_save_requires_explicit_restart', 0, async () => {
      const file = new MemoryFile();
      for (const raw of ['', '{"version":']) {
        file.text = raw;
        const archive = new Archive(file);
        let damaged = false;
        try {
          await archive.load();
        } catch (error) {
          damaged = error instanceof DamagedSave;
        }
        expect(damaged).assertTrue();
        expect((await writeError(archive, firstClue())).length).assertLarger(0);
        expect(file.text).assertEqual(raw);
        await archive.save(fresh());
        expect(await archive.load()).assertDeepEquals(fresh());
      }
    });

    it('A03_read_io_failure_blocks_reset_until_retry', 0, async () => {
      const file = new MemoryFile();
      file.text = encode(firstClue());
      file.readFails = true;
      const archive = new Archive(file);
      let message = '';
      try {
        await archive.load();
      } catch (error) {
        expect(error instanceof DamagedSave).assertFalse();
        message = (error as Error).message;
      }
      expect(message).assertEqual('模拟读取中断');
      expect(await writeError(archive, fresh())).assertContain('重新读取');
      expect(file.writes.length).assertEqual(0);
      file.readFails = false;
      expect(await archive.load()).assertDeepEquals(firstClue());
    });

    it('A04_save_snapshots_and_following_read_are_ordered', 0, async () => {
      const file = new MemoryFile();
      const archive = new Archive(file);
      const progress = firstClue();
      const first = archive.save(accept(fresh()));
      const second = archive.save(progress);
      const reading = archive.load();
      progress.done.length = 0;
      await first;
      await second;
      expect(await reading).assertDeepEquals(firstClue());
      expect(file.writes).assertDeepEquals([encode(accept(fresh())), encode(firstClue())]);
    });

    it('A05_first_flush_failure_leaves_no_save', 0, async () => {
      const file = new MemoryFile();
      const archive = new Archive(file);
      file.failures = 1;
      expect(await writeError(archive, firstClue())).assertEqual('模拟落盘失败');
      expect(file.text).assertUndefined();
      expect(await new Archive(file).load()).assertDeepEquals(fresh());
    });

    it('A06_failed_save_rolls_back_and_retry_succeeds', 0, async () => {
      const file = new MemoryFile();
      const archive = new Archive(file);
      const previous = accept(fresh());
      await archive.save(previous);
      file.failures = 1;
      expect(await writeError(archive, firstClue())).assertEqual('模拟落盘失败');
      expect(await new Archive(file).load()).assertDeepEquals(previous);
      await archive.save(firstClue());
      expect(await archive.load()).assertDeepEquals(firstClue());
    });

    it('A07_failed_rollback_blocks_writes_until_recovery', 0, async () => {
      const file = new MemoryFile();
      const archive = new Archive(file);
      await archive.save(firstClue());
      file.failures = 2;
      expect(await writeError(archive, fresh())).assertEqual('模拟落盘失败');
      expect(await writeError(archive, fresh())).assertContain('重新读取');
      expect(await archive.load()).assertDeepEquals(firstClue());
      await archive.save(fresh());
      expect(await archive.load()).assertDeepEquals(fresh());
    });

    it('A08_device_restores_ending_then_persists_restart', 0, async () => {
      const name = 'minute_seven_hypium_ending_' + Date.now();
      const writer = await openArchive(context, name);
      try {
        const withTape = investigate(firstClue(), 2);
        const withClock = investigate(visit(withTape, 2), 8);
        const closed = conclude(choose(withClock, 1));
        await writer.save(closed);
        await preferences.removePreferencesFromCache(context, name);
        const reader = await openArchive(context, name);
        const restored = await reader.load();
        expect(restored).assertDeepEquals(closed);
        expect(restored.ending).assertEqual(1);
        await reader.save(fresh());
        await preferences.removePreferencesFromCache(context, name);
        const reopened = await openArchive(context, name);
        expect(await reopened.load()).assertDeepEquals(fresh());
      } finally {
        await preferences.deletePreferences(context, name);
      }
    });

    it('A09_invalid_progress_never_reaches_the_file', 0, async () => {
      const file = new MemoryFile();
      const archive = new Archive(file);
      await archive.save(firstClue());
      const invalid = firstClue();
      invalid.done.push(0);
      expect((await writeError(archive, invalid)).length).assertLarger(0);
      expect(file.writes.length).assertEqual(1);
      expect(await archive.load()).assertDeepEquals(firstClue());
    });
  });
}
