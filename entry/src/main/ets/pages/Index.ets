import { common } from '@kit.AbilityKit';
import { Archive, DamagedSave, openArchive } from '../case/Archive';
import { CLUES, EVENTS, ROOMS, Progress, SceneEvent, accept, choose, clueIds, conclude, fresh, investigate,
  missing, verdictHint, visit } from '../case/Story';
import { BLUE, ChoiceTile, FieldRow, GRAY, INK, LIGHT, PAPER, RED, RULE } from './Parts';

const ART: Resource[] = [$r('app.media.record'), $r('app.media.cabinet'), $r('app.media.console')];
const NAV: string[] = ['现场', '线索板', '研判'];
const KEYS: string = 'ABCDEFGH';

@Entry
@ComponentV2
struct Index {
  @Local progress: Progress = fresh();
  @Local tab: number = 0;
  @Local detail: number = -1;
  @Local notice: string = '';
  @Local ready: boolean = false;
  @Local damaged: boolean = false;
  @Local ioError: boolean = false;
  @Local saveText: string = '正在读档';
  private archive?: Archive;
  private revision: number = 0;

  aboutToAppear(): void {
    this.restore();
  }

  onBackPress(): boolean {
    if (this.detail >= 0) {
      this.detail = -1;
      return true;
    }
    if (this.tab !== 0) {
      this.tab = 0;
      return true;
    }
    return false;
  }

  private async restore(): Promise<void> {
    this.ready = false;
    this.damaged = false;
    this.ioError = false;
    this.notice = '';
    this.detail = -1;
    try {
      if (!this.archive) {
        this.archive = await openArchive(getContext(this) as common.UIAbilityContext);
      }
      const loaded = await this.archive.load();
      this.progress = loaded;
      this.tab = loaded.ending ? 2 : 0;
      this.saveText = loaded.started ? '已读档' : '自动存档';
      this.ready = true;
      console.info('[MinuteSeven] load room=' + loaded.room + ' events=' + loaded.done.length +
        ' clues=' + clueIds(loaded).length + ' choice=' + loaded.choice + ' ending=' + loaded.ending);
    } catch (e) {
      this.damaged = e instanceof DamagedSave;
      this.notice = this.damaged ? (e as Error).message : '暂时读不到进度，请重新读取。已有记录会保留。';
    }
  }

  // 点击时立即反映剧情变化，异步回执只显示最后一次操作的结果。
  private async commit(next: Progress): Promise<void> {
    const epoch = ++this.revision;
    this.progress = next;
    this.saveText = '写入中';
    this.ioError = false;
    try {
      if (!this.archive) {
        throw new Error('尚未读档');
      }
      await this.archive.save(next);
      if (this.revision === epoch) {
        this.saveText = '已存档';
      }
    } catch {
      if (this.revision === epoch) {
        this.ioError = true;
        this.saveText = '保存失败，重试';
      }
    }
  }

  private saveRecovery(): void {
    this.getUIContext().showAlertDialog({
      title: '本次进度尚未写入',
      message: '可重试保存。如存储仍不可用，可放弃本次未保存的修改并读取此前的进度。',
      primaryButton: { value: '重新读档', action: () => { this.restore(); } },
      secondaryButton: { value: '重试保存', action: () => { this.commit(this.progress); } }
    });
  }

  private restart(): void {
    this.getUIContext().showAlertDialog({
      title: '重新调查这封来信？',
      message: '将清除当前节点、证据及结论。取消可保留本次调查。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '确认重开', fontColor: RED, action: () => {
        this.tab = 0;
        this.detail = -1;
        this.ready = true;
        this.damaged = false;
        this.notice = '';
        this.commit(fresh());
      } }
    });
  }

  private inspect(id: number): void {
    this.notice = missing(this.progress, id);
    if (!this.notice && !this.progress.done.includes(id)) {
      this.commit(investigate(this.progress, id));
    }
    this.detail = id;
  }

  private submitChoice(): void {
    const reason = verdictHint(this.progress);
    if (reason) {
      this.getUIContext().getPromptAction().showToast({ message: reason });
      return;
    }
    this.getUIContext().showAlertDialog({
      title: '把判断交给广播站？',
      message: '这次将以「' + (this.progress.choice === 1 ? '临时中断' : '排错版本') + '」结案。结案后可查阅记录，不能补查新证据。',
      primaryButton: { value: '再想想', action: () => {} },
      secondaryButton: { value: '提交判断', action: () => { this.commit(conclude(this.progress)); } }
    });
  }

  private stage(): string {
    if (this.progress.ending !== 0) {
      return '已结案';
    }
    if (this.progress.done.length === 12) {
      return '证据齐全';
    }
    if (this.progress.choice > 0) {
      return '核对推测';
    }
    return this.progress.done.length < 3 ? '走访现场' : '交叉查证';
  }

  @Builder
  action(title: string, control: string, handler: () => void) {
    Button(title, { type: ButtonType.Normal }).id(control).width('100%').height(49)
      .fontSize(17).fontWeight(FontWeight.Bold).fontColor(LIGHT)
      .backgroundColor(RED).onClick(handler)
  }

  @Builder
  masthead() {
    Row({ space: 8 }) {
      Text('M7').fontSize(16).fontWeight(FontWeight.Bold).fontColor(LIGHT)
        .backgroundColor(RED).padding({ left: 6, right: 6, top: 3, bottom: 3 })
      Text('校园广播站').fontSize(15).fontWeight(FontWeight.Bold).fontColor(INK)
      Blank()
      Text(this.saveText).id('saveState').fontSize(13)
        .fontColor(this.ioError ? RED : BLUE).onClick(() => { if (this.ioError) { this.saveRecovery(); } })
      if (this.progress.started) {
        Button('重开', { type: ButtonType.Normal }).padding(4).fontSize(14).fontColor(GRAY)
          .backgroundColor(PAPER).id('reset').onClick(() => this.restart())
      }
    }.height(52).width('100%').border({ width: { bottom: 1.5 }, color: INK })
  }

  @Builder
  letter() {
    Column({ space: 14 }) {
      Row() {
        Text('第七分钟').fontSize(39).fontWeight(FontWeight.Bold).fontColor(INK)
        Blank()
        Text('案件  01').fontColor(RED).fontWeight(FontWeight.Bold).fontSize(15)
      }.width('100%')
      Image($r('app.media.cover')).width('100%').aspectRatio(720 / 370).objectFit(ImageFit.Fill)
      Row() {
        Text('一封听众来信').fontSize(20).fontWeight(FontWeight.Bold).fontColor(INK)
        Blank()
        Text('18:42  收到').fontColor(GRAY).fontSize(13)
      }.width('100%').margin({ top: 6 })
      Text('“我在旧礼堂看了三十年的门。你们采访时问我，散场以后为什么还要留一盏灯。今晚我从头听到尾，怎么偏偏少了这段？”')
        .fontSize(17).fontColor(INK).lineHeight(28).width('100%')
      Text('来信人　陈师傅').width('100%').textAlign(TextAlign.End).fontColor(GRAY).fontSize(14)
      Divider().color(RULE)
      Text('今晚你值班。走访三个现场，找出缺失的一分钟，再决定怎样回复这封信。')
        .fontSize(15).fontColor(GRAY).lineHeight(23).width('100%')
    }.width('100%').padding({ top: 16, bottom: 16 })
  }

  @Builder
  tracker() {
    Row() {
      Text(this.stage()).fontColor(RED).fontWeight(FontWeight.Bold).fontSize(15)
      Blank()
      Text('节点  ' + this.progress.done.length + ' / 12     线索  ' + clueIds(this.progress).length + ' / 8')
        .fontColor(INK).fontWeight(FontWeight.Medium).fontSize(14)
    }.height(40).width('100%')
    Progress({ value: this.progress.done.length, total: 12, type: ProgressType.Linear })
      .width('100%').color(RED).backgroundColor('#E4DAC8').style({ strokeWidth: 4 })
  }

  @Builder
  scene(id: number) {
    Text(ROOMS[id]).id('room' + id).textAlign(TextAlign.Center).fontSize(16)
      .fontWeight(FontWeight.Bold).fontColor(this.progress.room === id ? LIGHT : INK)
      .layoutWeight(1).height(39).backgroundColor(this.progress.room === id ? INK : '#EBE3D4')
      .onClick(() => {
        if (this.progress.room !== id) {
          this.commit(visit(this.progress, id));
        }
      })
  }

  @Builder
  row(id: number) {
    FieldRow({ index: id, title: EVENTS[id].title, seen: this.progress.done.includes(id),
      blocked: missing(this.progress, id).length > 0, onInspect: (n: number) => { this.inspect(n); } })
  }

  @Builder
  field() {
    Column() {
      Row({ space: 3 }) {
        this.scene(0)
        this.scene(1)
        this.scene(2)
      }.width('100%').margin({ bottom: 13 })
      Image(ART[this.progress.room]).width('100%').aspectRatio(720 / 230).objectFit(ImageFit.Fill)
      Row() {
        Text(ROOMS[this.progress.room] + '手记').fontWeight(FontWeight.Bold).fontColor(INK).fontSize(21)
        Blank()
        Text('现场  0' + (this.progress.room + 1)).fontSize(13).fontColor(GRAY)
      }.width('100%').height(51).border({ width: { bottom: 1.5 }, color: INK })
      // 以事件本身而非列表中的位置作为标识，切换地点时创建对应的四行。
      ForEach(EVENTS.filter((item: SceneEvent) => item.room === this.progress.room), (item: SceneEvent) => {
        this.row(item.id)
      }, (item: SceneEvent) => item.id.toString())
      Text(this.progress.ending ? '案件已归档，可以回看已调查的内容。' :
        (this.progress.done.length === 12 ? '调查完毕。前往研判，给陈师傅一个答复。' : '点击条目调查或回看。缺少条件时，可查看下一步提示。'))
        .fontSize(14).fontColor(GRAY).lineHeight(21).width('100%').margin({ top: 13 })
    }.width('100%').padding({ top: 14, bottom: 18 })
  }

  @Builder
  fieldNote(id: number) {
    Column() {
      Column({ space: 15 }) {
        Row() {
          Text(ROOMS[this.progress.room] + '    /    现场手记').fontSize(14).fontColor(RED).fontWeight(FontWeight.Bold)
          Blank()
          Text(this.notice ? '待调查' : '已记录').fontSize(14).fontColor(GRAY)
        }.width('100%')
        Text(EVENTS[id].title).fontSize(24).fontWeight(FontWeight.Bold).fontColor(INK).width('100%')
        Divider().color(INK)
        Text(this.notice || EVENTS[id].text).width('100%').fontColor(INK).fontSize(17).lineHeight(28)
        if (!this.notice && EVENTS[id].clue >= 0) {
          Text('线索  ' + KEYS.charAt(EVENTS[id].clue) + '    ' + CLUES[EVENTS[id].clue].title)
            .fontColor(BLUE).fontSize(16).fontWeight(FontWeight.Bold).padding(14)
            .width('100%').backgroundColor('#DCEBE4')
        }
        this.action('返回现场', 'returnField', () => { this.detail = -1; })
      }.padding(21).width('100%').backgroundColor(PAPER)
        .border({ width: { top: 6 }, color: RED })
    }.padding(20).width('100%').height('100%').justifyContent(FlexAlign.Center)
      .backgroundColor('#AA111427').onClick(() => {})
  }

  @Builder
  card(id: number) {
    Column({ space: 8 }) {
      Row({ space: 10 }) {
        Text(KEYS.charAt(id)).fontWeight(FontWeight.Bold).fontSize(16)
          .fontColor(LIGHT).backgroundColor(BLUE).width(27).height(27).textAlign(TextAlign.Center)
        Text(CLUES[id].title).fontSize(18).fontColor(INK).fontWeight(FontWeight.Bold)
        Blank()
        Text(ROOMS[CLUES[id].room]).fontSize(13).fontColor(GRAY)
      }.width('100%')
      Text(CLUES[id].text).width('100%').fontColor(INK).fontSize(15).lineHeight(23)
    }.width('100%').padding(14).backgroundColor(LIGHT)
      .border({ width: { left: 3 }, color: BLUE })
  }

  @Builder
  board() {
    Column({ space: 12 }) {
      Text('线索板').fontSize(26).fontColor(INK).fontWeight(FontWeight.Bold).width('100%')
      Text('按材料编号排列。先分清采访的时间和实际播出的时间。')
        .fontColor(GRAY).fontSize(15).lineHeight(22).width('100%')
      if (clueIds(this.progress).length === 0) {
        Image($r('app.media.cabinet')).width('100%').aspectRatio(720 / 230)
        Text('还没有收录材料。试着从录音棚的采访提纲开始。').fontSize(16)
          .lineHeight(24).fontColor(INK).width('100%')
        this.action('前往录音棚', 'goStudio', () => { this.tab = 0; this.commit(visit(this.progress, 0)); })
      } else {
        ForEach(clueIds(this.progress), (id: number) => {
          this.card(id)
        }, (id: number) => id.toString())
      }
    }.padding({ top: 16, bottom: 22 }).width('100%')
  }

  @Builder
  finding() {
    Column({ space: 15 }) {
      Text('少掉的一分钟去了哪里？').width('100%').fontWeight(FontWeight.Bold)
        .fontSize(23).fontColor(INK)
      Text('选中解释会暂存推测。结案前，你仍可以修改判断或回到现场补查。')
        .fontSize(15).lineHeight(22).fontColor(GRAY).width('100%')
      ChoiceTile({ index: 1, current: this.progress.choice,
        onPick: (n: number) => { this.commit(choose(this.progress, n)); } })
      ChoiceTile({ index: 2, current: this.progress.choice,
        onPick: (n: number) => { this.commit(choose(this.progress, n)); } })
      Column({ space: 6 }) {
        Text('证据核验').fontSize(15).fontWeight(FontWeight.Bold).fontColor(RED).width('100%')
        Text(verdictHint(this.progress) || (this.progress.choice === 1 ?
          '有足够材料提交初步判断。时长有差异，能否证明发生过中断？' : '两份移交文件和播出队列已经对应，切换记录也已核实。'))
          .fontSize(15).fontColor(INK).lineHeight(23).width('100%')
      }.padding(15).width('100%').backgroundColor('#F3E3C5')
      Button('提交结论', { type: ButtonType.Normal }).id('submit').fontSize(17).fontWeight(FontWeight.Bold)
        .fontColor(LIGHT).backgroundColor(RED).width('100%').height(49)
        .enabled(!verdictHint(this.progress)).onClick(() => this.submitChoice())
    }.width('100%').padding({ top: 20, bottom: 20 })
  }

  @Builder
  outcome() {
    Column({ space: 14 }) {
      Text(this.progress.ending === 1 ? '结局  01     /     误判' : '结局  02     /     查明')
        .fontSize(14).fontWeight(FontWeight.Bold).fontColor(RED).width('100%')
      Text(this.progress.ending === 1 ? '撤回的勘误' : '补播通知')
        .fontSize(33).fontWeight(FontWeight.Bold).fontColor(INK).width('100%')
      Image(this.progress.ending === 1 ? $r('app.media.console') : $r('app.media.record'))
        .width('100%').aspectRatio(720 / 230)
      Text(this.progress.ending === 1 ?
        '广播站把「临时中断」写进了勘误。第二天，值班员拿来整晚的切换表。两个报时之间没有一次切换。勘误被撤回，陈师傅还在等一个答案。' :
        '晚班表错排了尾码 07 的彩排版。次日 18:30，主持人换上尾码 08 的正式版，在第七分钟把话筒还给了陈师傅。')
        .width('100%').fontSize(17).lineHeight(27).fontColor(INK)
      Text(this.progress.ending === 1 ? '时长证明少了一分钟。追查文件尾码，才能解释原因。' :
        '“总得等最后一个人走嘛。”\n那晚，旧礼堂的灯多亮了一分钟。')
        .fontSize(16).fontWeight(FontWeight.Medium).lineHeight(25).fontColor(BLUE)
        .padding(14).width('100%').backgroundColor('#DCEBE4')
      this.action('重新调查', 'replay', () => this.restart())
    }.width('100%').padding({ top: 16, bottom: 20 })
  }

  @Builder
  nav(i: number) {
    Column({ space: 5 }) {
      Text('0' + (i + 1)).fontColor(this.tab === i ? '#FFC04C' : GRAY).fontSize(12)
      Text(i === 2 && this.progress.ending ? '结案' : NAV[i]).fontColor(this.tab === i ? LIGHT : INK)
        .fontSize(16).fontWeight(FontWeight.Bold)
    }.layoutWeight(1).height(56).justifyContent(FlexAlign.Center).id('tab' + i)
      .backgroundColor(this.tab === i ? INK : '#EAE3D6').onClick(() => { this.tab = i; })
  }

  build() {
    Stack() {
      if (!this.ready) {
        Column({ space: 20 }) {
          if (this.notice) {
            Text(this.notice).fontSize(17).lineHeight(26).fontColor(INK)
            this.action('重新读取', 'reread', () => { this.restore(); })
            if (this.damaged) {
              Button('放弃损坏存档并重开').backgroundColor(INK).onClick(() => this.restart())
            }
          } else {
            LoadingProgress().width(35).height(35).color(RED)
          }
        }.padding(22).width('100%').height('100%').justifyContent(FlexAlign.Center)
      } else {
        Column() {
          this.masthead()
          if (!this.progress.started) {
            Scroll() {
              this.letter()
            }.layoutWeight(1).width('100%').align(Alignment.TopStart)
            this.action('接受调查    →', 'start', () => { this.commit(accept(this.progress)); })
          } else {
            this.tracker()
            if (this.tab === 0) {
              Scroll() {
                this.field()
              }.layoutWeight(1).width('100%').align(Alignment.TopStart)
            } else if (this.tab === 1) {
              Scroll() {
                this.board()
              }.layoutWeight(1).width('100%').align(Alignment.TopStart)
            } else {
              Scroll() {
                if (this.progress.ending) {
                  this.outcome()
                } else {
                  this.finding()
                }
              }.layoutWeight(1).width('100%').align(Alignment.TopStart)
            }
            Row({ space: 2 }) {
              this.nav(0)
              this.nav(1)
              this.nav(2)
            }.width('100%')
          }
        }.padding({ left: 17, right: 17, bottom: 12 }).width('100%').height('100%')
        if (this.detail >= 0) {
          this.fieldNote(this.detail)
        }
      }
    }.width('100%').height('100%').backgroundColor(PAPER)
  }
}
