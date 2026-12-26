import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { Progress, decode, encode, fresh } from './Story';

const KEY = 'case_progress';
// 进度只含编号、标记和版本，正常不足 200 个字符。为旧版本和中文留有余量。
const MAX_SIZE = 1024;

export class DamagedSave extends Error {
  constructor() {
    super('存档不完整或版本不兼容，请重读或确认重新开始。');
    this.name = 'DamagedSave';
  }
}

// undefined 表示键不存在。已存在的空文本是坏档，不能静默当作第一次进入。
export interface ArchivePort {
  read(): Promise<string | undefined>;
  replace(raw: string | undefined): Promise<void>;
}

class LocalFile implements ArchivePort {
  private store: preferences.Preferences;

  constructor(store: preferences.Preferences) {
    this.store = store;
  }

  async read(): Promise<string | undefined> {
    if (!await this.store.has(KEY)) {
      return undefined;
    }
    const raw = await this.store.get(KEY, '');
    return typeof raw === 'string' ? raw : '';
  }

  async replace(raw: string | undefined): Promise<void> {
    if (raw === undefined) {
      await this.store.delete(KEY);
    } else {
      await this.store.put(KEY, raw);
    }
    await this.store.flush();
  }
}

enum State { New, Ready, Damaged, Retry }

export class Archive {
  private port: ArchivePort;
  private state: State = State.New;
  private committed: string | undefined = undefined;
  private rollbackPending: boolean = false;
  private tail: Promise<void> = Promise.resolve();

  constructor(port: ArchivePort) {
    this.port = port;
  }

  // 读操作同样排队，重读不会越过尚未落盘的操作。单次失败由调用方处理。
  private serial<T>(work: () => Promise<T>): Promise<T> {
    const result = this.tail.then(work);
    this.tail = result.then(() => {}, () => {});
    return result;
  }

  private async restore(): Promise<Progress> {
    // 端口异常直接上抛。只有拿到内容后才可能判定为损坏。
    this.state = State.Retry;
    if (this.rollbackPending) {
      await this.port.replace(this.committed);
      this.rollbackPending = false;
    }
    const raw = await this.port.read();
    this.committed = raw;
    if (raw === undefined) {
      this.state = State.Ready;
      return fresh();
    }
    try {
      // Story.decode 统一检查文本长度、事件顺序与结局条件。
      const value = decode(raw);
      this.state = State.Ready;
      return value;
    } catch {
      this.state = State.Damaged;
      throw new DamagedSave();
    }
  }

  async load(): Promise<Progress> {
    return this.serial(() => this.restore());
  }

  async save(s: Progress): Promise<void> {
    // 入队时固定内容，防止点击过快或后续编辑改写已排队的进度。
    const raw = encode(s);
    if (raw.length > MAX_SIZE) {
      throw new Error('进度超出存档容量');
    }
    return this.serial(async () => {
      if (this.state === State.New) {
        await this.restore();
      }
      if (this.state === State.Retry) {
        throw new Error('请先重新读取存档');
      }
      if (this.state === State.Damaged && raw !== encode(fresh())) {
        throw new DamagedSave();
      }
      try {
        await this.port.replace(raw);
        this.committed = raw;
        this.state = State.Ready;
      } catch (error) {
        // put 成功后 flush 仍可能失败。撤回缓存，若撤回也失败则只允许重读修复。
        const previous = this.state;
        this.state = State.Retry;
        this.rollbackPending = true;
        await this.port.replace(this.committed);
        this.rollbackPending = false;
        this.state = previous;
        throw error as Error;
      }
    });
  }
}

export async function openArchive(context: common.UIAbilityContext,
  name: string = 'minute_seven'): Promise<Archive> {
  const store = await preferences.getPreferences(context, { name: name });
  return new Archive(new LocalFile(store));
}
