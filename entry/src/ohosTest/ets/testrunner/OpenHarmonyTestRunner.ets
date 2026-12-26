import { abilityDelegatorRegistry, TestRunner } from '@kit.TestKit';
import { Want } from '@kit.AbilityKit';

export default class OpenHarmonyTestRunner implements TestRunner {
  onPrepare(): void {
    // 设备存储实验使用专属临时文件，其余用例在内存中运行。均不访问用户存档。
  }

  async onRun(): Promise<void> {
    const args = abilityDelegatorRegistry.getArguments();
    const delegator = abilityDelegatorRegistry.getAbilityDelegator();
    const target: Want = {
      bundleName: args.bundleName,
      moduleName: args.parameters['-m'],
      abilityName: 'TestAbility'
    };
    try {
      await delegator.startAbility(target);
    } catch (error) {
      await delegator.finishTest('启动 TestAbility 失败：' + (error as Error).message, -1);
    }
  }
}
