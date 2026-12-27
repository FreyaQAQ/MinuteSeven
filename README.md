# 第七分钟

> “散场以后，为什么还要给空礼堂留一盏灯？”
>
> 陈师傅记得自己回答过这个问题。今晚的广播里，他却没听见答案。

这是一个在手机上阅读、调查和作出判断的短篇推理故事。你是校园广播站的值班编辑，手上只有一封信。三处现场均可先行进入，人物会根据已经找到的材料提供信息。故事里的时间和录音均以虚构文字呈现，应用不读取麦克风或个人文件，也不需要联网。

[观看模拟器实录](docs/investigation.mp4)　 [阅读软件需求说明书](docs/软件需求说明书.md)　 [查看运行记录](docs/checks/route.txt)

<table>
<tr><td><img width="242" alt="来信与录音带" src="docs/screens/01-letter.jpeg"></td><td><img width="242" alt="录音棚和四个调查节点" src="docs/screens/02-field.jpeg"></td><td><img width="242" alt="第一轮得到的提纲、母带和时钟证据" src="docs/screens/06-board.jpeg"></td></tr>
<tr><td align="center">来信</td><td align="center">走访</td><td align="center">交叉查证</td></tr>
</table>

## 第一次值班

接受调查后，可以先试着核对录音棚的导出备注。暂时无法查阅时，点「看条件」就能知道该去哪儿、还差哪份材料。在「线索板」查看证据来源。在「研判」选择解释后可返回现场，直到确认提交才锁定结局。点击「重开」需要再次确认。

只有当前调查占用一个存档位。右上角出现「已存档」后再退出。存档包括当前地点、按先后顺序记下的事件、尚未提交的判断和结局。证据卡根据已查事件生成，重复查看不增加数量。

## 在 DevEco Studio 中运行

本次使用 Windows、DevEco Studio 5.0.13.230、HarmonyOS SDK 5.0.5（API 17）、Huawei_Phone 模拟器、Hypium 1.0.21。运行模块为 entry，包名 `com.freyaqaq.minuteseven`。

1. 克隆仓库，建议使用简短的英文目录。用 DevEco Studio 打开含 `build-profile.json5` 的工程根目录，等待 OHPM 同步完成。
2. 准备 API 17 手机模拟器。运行 entry 的 EntryAbility，看到听众来信即可开始。调试包未附个人签名，真机运行需在本机配置签名。
3. 命令行复测时，先配置 DevEco 配套 JBR、Node、SDK、HDC、Hvigor 与 OHPM。以下 PowerShell 命令适用于允许安装未签名调试包的本地模拟器，设备号按实际输出选择。

```powershell
ohpm install
hvigorw --mode module -p product=default -p module=entry@default -p buildMode=debug assembleHap --no-daemon
hvigorw --mode module -p product=default -p module=entry@ohosTest -p buildMode=debug assembleHap --no-daemon
hdc list targets
$target = '127.0.0.1:5555'
$bundle = 'com.freyaqaq.minuteseven'
hdc -t $target install -r entry/build/default/outputs/default/entry-default-unsigned.hap entry/build/default/outputs/ohosTest/entry-ohosTest-unsigned.hap
hdc -t $target shell aa test -b $bundle -m entry_test -s unittest OpenHarmonyTestRunner -w 60000
hdc -t $target shell aa start -a EntryAbility -b $bundle
```

## 复盘一处界面故障

[剧情与存储测试](docs/checks/first.txt)全部通过后，手动从播控室切到资料室，仍看到了「查播出时钟」。静态函数能正确给出节点条件，页面上复用的旧行却仍带着前一地点的编号。

| [修复前](docs/checks/room-before.jpeg) | [修复后](docs/checks/room-after.jpeg) |
| --- | --- |
| 资料室标题下显示 09～12 | 资料室显示 05～08，第一项是「查借调簿」 |

[修改 26cfd93](https://github.com/FreyaQAQ/MinuteSeven/commit/26cfd93) 把四处固定位置的数值传参改为先按地点过滤事件，再用事件编号作为 ForEach 的键。重新运行同一切换路径，同时重跑 [27 项 Hypium 用例](docs/checks/final.txt)，检查界面与数据两层。

<details>
<summary>展开查看结局条件与重启验收（含剧透）</summary>

界面编号从 01 起，源码下标从 0 起。编号连续不代表调查只能按此顺序进行。

| 路径 | 做法 | 可见结果 |
| --- | --- | --- |
| 跳步 | 接案后直接查 04 | 提示先完成 02、03，计数仍为零 |
| 早判 | 查 01、03、09 获得 A、B、F | 选择排错版本只暂存，改选临时中断并确认后进入「撤回的勘误」 |
| 重开 | 先取消，再确认重开 | 取消不会丢失结局，确认后回到来信 |
| 中途退出 | 重新调查 01～07，在研判页暂选排错版本，再回到资料室 | 强停重启后仍在资料室，7 个节点、4 张线索和原推测均保留 |
| 继续调查 | 查 08～12，核对文件尾码与切换记录 | 12 个节点与 8 张证据齐全。提交排错版本后进入「补播通知」。再次强停重启仍能回看结局 |

```powershell
hdc -t $target shell pidof $bundle
hdc -t $target shell aa force-stop $bundle
hdc -t $target shell pidof $bundle
hdc -t $target shell aa start -a EntryAbility -b $bundle
hdc -t $target shell pidof $bundle
```

停止后的中间一次进程查询应为空。[实际查询记录](docs/checks/route.txt)中，调查中途的应用进程号从 18948 变为 24887，结案后的另一次重启则变为 479。设备时间与剧情时间彼此独立。

</details>

### 实录说明

模拟器由 HDC 驱动，按可见控件定位、点击、滑动和读取界面。录屏约 2 分 52 秒，由同一存档的两段原始采集顺接。线索板第一屏只能看到 A 至 D，第一次检查脚本提前查找屏幕下方的 E，采集在此中止。第二次从该页继续，滑动到下半屏核对后再结案。保留两段内的实际操作时序，跳过全黑或带异常黑带的无效采样。截图 19 取自同次采集的清晰原始帧。

## 工程索引

- [Story.ets](entry/src/main/ets/case/Story.ets) 定义事件前置条件、线索、判定与存档校验。[18 项剧情用例](entry/src/ohosTest/ets/test/Story.test.ets)用不同顺序验证同一现场。
- [Archive.ets](entry/src/main/ets/case/Archive.ets) 负责串行读写、损坏判断与写入失败回滚。[9 项存储用例](entry/src/ohosTest/ets/test/Archive.test.ets)包含两个独立的真实 Preferences 文件实验。IO 失败可以重读，损坏时可确认重开。卸载或清除应用数据会丢失调查。
- [Index.ets](entry/src/main/ets/pages/Index.ets) 持有整份进度。[Parts.ets](entry/src/main/ets/pages/Parts.ets) 的行和选项接收参数并上报操作。实现时参考华为 [@Param](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-new-param/)、[@Event](https://developer.huawei.com/consumer/cn/doc/harmonyos-Guides/arkts-new-event/) 与 [@Builder 刷新说明](https://developer.huawei.com/consumer/cn/doc/harmonyos-faqs/faqs-arkui-1078/)。

单人项目，仓库账号为 FreyaQAQ。Codex 辅助编写需求、故事、图形与代码，并执行设备测试、录制和文档整理。
