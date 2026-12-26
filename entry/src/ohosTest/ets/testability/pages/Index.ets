@Entry
@ComponentV2
struct TestPanel {
  build() {
    Column({ space: 14 }) {
      Text('第七分钟').fontSize(25).fontWeight(FontWeight.Bold)
      Text('正在核对调查路径和断点存档').fontSize(15)
    }.justifyContent(FlexAlign.Center).width('100%').height('100%')
  }
}
