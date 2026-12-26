// 只存玩家做过的事。证据归属、可访问节点和结案条件都由下方目录推导。
export interface Progress {
  version: number;
  started: boolean;
  room: number;
  done: number[];
  choice: number;
  ending: number;
}

export interface SceneEvent {
  id: number;
  room: number;
  title: string;
  text: string;
  needs: number[];
  clue: number;
}

export interface Evidence {
  title: string;
  text: string;
  room: number;
}

export const ROOMS: string[] = ['录音棚', '资料室', '播控室'];

export const CLUES: Evidence[] = [
  { room: 0, title: '采访提纲', text: '06:00～07:00 是陈师傅讲旧礼堂留灯的段落，之后还有一分钟片尾。' },
  { room: 0, title: '母带波形', text: '母带长 08:00。第七分钟能听清陈师傅的回答，录制时没有漏掉。' },
  { room: 0, title: '导出备注', text: '彩排版剪去第七分钟，保留片尾，全长 07:00。正式版未删节。' },
  { room: 1, title: '双份移交单', text: '同一期节目的两份音频同时交给播控室，接收栏都有签名。' },
  { room: 1, title: '版本对照表', text: '文件尾码 08 对应正式版，尾码 07 对应删去礼堂访谈的彩排版。' },
  { room: 2, title: '播出时钟', text: '节目从 18:30 连续播到 18:37，实际只占七分钟。时长不能独自证明原因。' },
  { room: 2, title: '播出队列', text: '18:30 实际播放的文件尾码是 07，与彩排版的登记编号一致。' },
  { room: 2, title: '切换记录', text: '本档节目内没有插播、手动切换或中断，片尾后正常接入下一档。' }
];

// 三处都有起点。找到提纲后可直接查母带，也可以沿借调簿或播出时钟追查。
export const EVENTS: SceneEvent[] = [
  {
    id: 0, room: 0, title: '读采访提纲', needs: [], clue: 0,
    text: '提纲上圈出了 06:00～07:00，旁边写着「陈师傅，旧礼堂最后一盏灯」。下一行是片尾致谢。来信里说没听见的，正是圈起来的这一分钟。'
  },
  {
    id: 1, room: 0, title: '询问主持人', needs: [0], clue: -1,
    text: '主持人小满指着红圈说：「他说散场后还得给扫地的同学留一盏灯。我记得这句，因为彩排赶时间，剪掉哪一段，我们商量了好久。」'
  },
  {
    id: 2, room: 0, title: '检查原始波形', needs: [0], clue: 1,
    text: '把播放头移到第六分钟末，钥匙串响了两声，陈师傅说：「总得等最后一个人走嘛。」人声一直延续到片尾音乐响起，母带在 08:00 结束。'
  },
  {
    id: 3, room: 0, title: '核对导出备注', needs: [1, 2], clue: 2,
    text: '按小满说的日期翻到导出备注。正式版照母带导出，另存的彩排版把第七分钟整段剪掉，片尾向前挪了一分钟。两份文件都能完整播完。'
  },
  {
    id: 4, room: 1, title: '查借调簿', needs: [], clue: -1,
    text: '借调簿把这期节目记在「校园声音」一栏。原本只够写一个编号的格子被铅笔分成了两半，下面留着档案员阿宁的签名。'
  },
  {
    id: 5, room: 1, title: '询问档案员', needs: [0, 4], clue: -1,
    text: '阿宁对照提纲认出了节目：「礼堂那期？两份都要留，光看节目名分不出来。移交单夹在借调簿的封底，找有折角的那张。」'
  },
  {
    id: 6, room: 1, title: '取回移交单', needs: [5], clue: 3,
    text: '折角纸上有两行相同的节目名，接收地点都是播控室。签收人一笔连着写了两个勾，移交时间也相同。两份音频都送到了值班台。'
  },
  {
    id: 7, room: 1, title: '比对版本', needs: [3, 6], clue: 4,
    text: '将移交单的两行文件名和导出备注逐一核对。尾码 08 标着「正式」，尾码 07 标着「彩排」。现在只要找到实际播放的文件名，就能认出是哪一份。'
  },
  {
    id: 8, room: 2, title: '查播出时钟', needs: [], clue: 5,
    text: '时钟纸带上，节目信号从 18:30 连续走到 18:37，接着是下一档的报时。七分钟里没有空白，但纸带只记时间，看不出声音来自哪一路。'
  },
  {
    id: 9, room: 2, title: '询问值班员', needs: [8], clue: -1,
    text: '值班员望着纸带说：「我听见了片尾，才接下一档。你要查放了什么，看队列里的已播条目。要查中途有没有人切走，得看旁边的切换记录。」'
  },
  {
    id: 10, room: 2, title: '读取播出队列', needs: [7, 9], clue: 6,
    text: '展开 18:30 的已播条目，屏幕上被截短的文件名终于露出了尾码 07。对照资料室的登记表，排进当晚队列的正是删去礼堂访谈的彩排版。'
  },
  {
    id: 11, room: 2, title: '核对切换记录', needs: [9], clue: 7,
    text: '切换台只记下两次动作，18:30 接入节目，18:37 接入下一档。两条记录之间没有插播，也没有手动中断。缺少的那一分钟不能归咎于临时切换。'
  }
];

const VERSION: number = 1;
const LETTERS: string = 'ABCDEFGH';

export function fresh(): Progress {
  return { version: VERSION, started: false, room: 0, done: [], choice: 0, ending: 0 };
}

function copy(s: Progress): Progress {
  return {
    version: s.version, started: s.started, room: s.room, done: s.done.slice(), choice: s.choice, ending: s.ending
  };
}

function validIndex(value: number, size: number): boolean {
  return Number.isInteger(value) && value >= 0 && value < size;
}

export function accept(s: Progress): Progress {
  if (s.started) {
    throw new Error('已经接受调查，请继续查证');
  }
  const next = copy(s);
  next.started = true;
  return next;
}

export function visit(s: Progress, room: number): Progress {
  if (!s.started) {
    throw new Error('请先接受调查');
  }
  if (!validIndex(room, ROOMS.length)) {
    throw new Error('地点不存在');
  }
  const next = copy(s);
  next.room = room;
  return next;
}

// 和现场按钮共用一套入口判断。结案后已调查的内容仍能回看。
export function missing(s: Progress, id: number): string {
  if (!validIndex(id, EVENTS.length)) {
    return '调查节点不存在';
  }
  if (!s.started) {
    return '请先接受调查';
  }
  const event = EVENTS[id];
  if (s.room !== event.room) {
    return '请前往' + ROOMS[event.room];
  }
  if (s.done.includes(id)) {
    return '';
  }
  if (s.ending !== 0) {
    return '已经结案，重开后可继续调查';
  }
  const pending: string[] = [];
  for (const need of event.needs) {
    if (!s.done.includes(need)) {
      const prior = EVENTS[need];
      pending.push(ROOMS[prior.room] + '「' + prior.title + '」');
    }
  }
  return pending.length === 0 ? '' : '请先完成' + pending.join('、');
}

export function investigate(s: Progress, id: number): Progress {
  const reason = missing(s, id);
  if (reason) {
    throw new Error(reason);
  }
  const next = copy(s);
  if (!next.done.includes(id)) {
    next.done.push(id);
  }
  return next;
}

export function clueIds(s: Progress): number[] {
  const found: number[] = [];
  for (const event of EVENTS) {
    if (event.clue >= 0 && s.done.includes(event.id)) {
      found.push(event.clue);
    }
  }
  return found;
}

export function choose(s: Progress, choice: number): Progress {
  if (!s.started) {
    throw new Error('请先接受调查');
  }
  if (s.ending !== 0) {
    throw new Error('已经结案，不能修改判断');
  }
  if (choice !== 1 && choice !== 2) {
    throw new Error('请选择临时中断或排错版本');
  }
  const next = copy(s);
  next.choice = choice;
  return next;
}

export function verdictHint(s: Progress): string {
  if (!s.started) {
    return '请先接受调查';
  }
  if (s.ending !== 0) {
    return '已经结案，可回看记录或重开调查';
  }
  if (s.choice === 0) {
    return '请先选择临时中断或排错版本';
  }
  const found = clueIds(s);
  const gaps: string[] = [];
  for (const id of [0, 1, 5]) {
    if (!found.includes(id)) {
      gaps.push(LETTERS.charAt(id) + ' ' + CLUES[id].title);
    }
  }
  if (gaps.length > 0) {
    return '初步判断还缺' + gaps.join('、');
  }
  // A、B 和 F 只说明少了一分钟。排错版本还必须查清文件来源、播放队列和切换记录。
  if (s.choice === 2 && (s.done.length !== EVENTS.length || found.length !== CLUES.length)) {
    for (const event of EVENTS) {
      if (!s.done.includes(event.id)) {
        return '推测已保留，请到' + ROOMS[event.room] + '「' + event.title + '」';
      }
    }
    return '证据尚未收齐，请核对线索板';
  }
  return '';
}

export function conclude(s: Progress): Progress {
  const reason = verdictHint(s);
  if (reason) {
    throw new Error(reason);
  }
  const next = copy(s);
  next.ending = next.choice;
  return next;
}

// 按原次序校验前置节点，防止把后置事件挪到前面后仍凭最终数量通过。
function check(s: Progress): void {
  if (!s || s.version !== VERSION || typeof s.started !== 'boolean' || !validIndex(s.room, ROOMS.length) ||
    !validIndex(s.choice, 3) || !validIndex(s.ending, 3) || !Array.isArray(s.done) || s.done.length > EVENTS.length) {
    throw new Error('存档版本或进度字段无效');
  }
  if (!s.started && (s.room !== 0 || s.done.length > 0 || s.choice !== 0 || s.ending !== 0)) {
    throw new Error('未接案的存档不能包含调查进度');
  }
  const prior = new Set<number>();
  for (const id of s.done) {
    if (!validIndex(id, EVENTS.length) || prior.has(id)) {
      throw new Error('存档的调查编号无效或重复');
    }
    for (const need of EVENTS[id].needs) {
      if (!prior.has(need)) {
        throw new Error('存档缺少前置调查或顺序错误');
      }
    }
    prior.add(id);
  }
  if (s.ending !== 0) {
    const before = copy(s);
    before.ending = 0;
    if (s.choice !== s.ending || verdictHint(before) !== '') {
      throw new Error('存档的结局与证据或判断不符');
    }
  }
}

export function encode(s: Progress): string {
  check(s);
  return JSON.stringify(copy(s));
}

export function decode(raw: string): Progress {
  if (typeof raw !== 'string' || raw.length === 0 || raw.length > 1024) {
    throw new Error('存档长度无效');
  }
  let progress: Progress;
  try {
    progress = JSON.parse(raw) as Progress;
  } catch {
    throw new Error('存档内容无法解析');
  }
  check(progress);
  return copy(progress);
}
