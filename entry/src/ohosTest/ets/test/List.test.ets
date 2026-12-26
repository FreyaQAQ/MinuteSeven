import { common } from '@kit.AbilityKit';
import storyTest from './Story.test';
import archiveTest from './Archive.test';

export default function testsuite(context: common.UIAbilityContext): void {
  storyTest();
  archiveTest(context);
}
