// 视图只接收父级计算出的状态，不在子组件中保留第二份剧情进度。
export const INK = '#20243C';
export const PAPER = '#F8F3E9';
export const LIGHT = '#FFFDF7';
export const GRAY = '#625F66';
export const RED = '#B53522';
export const RULE = '#DACFBA';
export const BLUE = '#216567';

@ComponentV2
export struct FieldRow {
  @Param index: number = 0;
  @Param title: string = '';
  @Param seen: boolean = false;
  @Param blocked: boolean = false;
  @Event onInspect: (id: number) => void = () => {};

  build() {
    Row({ space: 14 }) {
      Text(this.index < 9 ? '0' + (this.index + 1) : (this.index + 1).toString())
        .fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.seen ? LIGHT : INK)
        .width(35).height(35).textAlign(TextAlign.Center)
        .backgroundColor(this.seen ? BLUE : (this.blocked ? '#E5DFD3' : '#FFC04C'))
      Text(this.title).fontSize(17).fontWeight(FontWeight.Bold).layoutWeight(1)
        .fontColor(this.blocked ? GRAY : INK)
      Text(this.seen ? '回看' : (this.blocked ? '看条件' : '调查'))
        .fontSize(14).fontColor(this.seen ? BLUE : (this.blocked ? GRAY : RED))
      Text('›').fontSize(24).fontColor(INK)
    }.width('100%').height(61).id('event' + this.index)
      .border({ width: { bottom: 1 }, color: RULE })
      .onClick(() => this.onInspect(this.index))
  }
}

@ComponentV2
export struct ChoiceTile {
  @Param index: number = 1;
  @Param current: number = 0;
  @Event onPick: (index: number) => void = () => {};

  build() {
    Row({ space: 12 }) {
      Text(this.index === 1 ? 'A' : 'B').fontSize(19).fontWeight(FontWeight.Bold)
        .fontColor(this.current === this.index ? INK : GRAY)
        .backgroundColor(this.current === this.index ? '#FFC04C' : '#EFEADF')
        .width(35).height(35).textAlign(TextAlign.Center)
      Column({ space: 5 }) {
        Text(this.index === 1 ? '临时中断' : '排错版本')
          .fontWeight(FontWeight.Bold).fontSize(18).fontColor(this.current === this.index ? LIGHT : INK)
        Text(this.index === 1 ? '播出过程中临时切走了一分钟。' : '播出时选中了较短的彩排文件。')
          .fontSize(13).fontColor(this.current === this.index ? '#E3DFD6' : GRAY)
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
    }.width('100%').padding(15).id('choice' + this.index)
      .backgroundColor(this.current === this.index ? INK : LIGHT)
      .border({ width: 1, color: this.current === this.index ? INK : RULE })
      .onClick(() => this.onPick(this.index))
  }
}
