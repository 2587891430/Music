import { RecommendPage } from './RecommendPage';
import { DiscoveryPage } from './DiscoveryPage';
import { MyMusicPage } from './MyMusicPage';
import { OnlinePage } from './OnlinePage';
import { AudioPlayerManager } from '../managers/AudioPlayerManager';
import { MiniPlayer } from './MiniPlayer';
import { bgResource } from '../utils/BgHelper';
import { Theme } from '../utils/Theme';

@Builder export function LayoutPageBuilder() { LayoutPage() }

@Entry
@Component
struct LayoutPage {
  @State currentIndex: number = 0;
  @StorageProp('playerManager') playerManager: AudioPlayerManager = new AudioPlayerManager();
  @StorageProp('bgImage') bgImage: string = 'app.media.artist_01';

  private tabIconsActive: Resource[] = [
    $r('app.media.ic_music_note'),
    $r('app.media.ic_search_active'),
    $r('app.media.ic_download'),
    $r('app.media.ic_user_active')
  ];
  private tabIconsInactive: Resource[] = [
    $r('app.media.ic_music_note_gray'),
    $r('app.media.ic_search'),
    $r('app.media.ic_download'),
    $r('app.media.ic_user')
  ];

  @Builder tabBuilder(title: string, index: number) {
    Column() {
      Image(this.currentIndex === index ? this.tabIconsActive[index] : this.tabIconsInactive[index])
        .width(20).height(20)
      Text(title).fontSize(10)
        .fontColor(this.currentIndex === index ? Theme.accent : Theme.textMuted).margin({ top: 2 })
    }.width('100%').height('100%').justifyContent(FlexAlign.Center)
      .onClick(() => { this.currentIndex = index; })
  }

  build() {
    Stack() {
      Image(bgResource(this.bgImage))
        .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(0.12).blur(4)

      Column().width('100%').height('100%')
        .linearGradient({ direction: GradientDirection.Bottom, colors: [['#0a0a0a', 0.0], ['#0a0a0a', 0.7], ['#0a0a0a', 1.0]] })

      Column() {
        Tabs({ barPosition: BarPosition.End, index: this.currentIndex }) {
          TabContent() { RecommendPage() }
            .backgroundColor(Color.Transparent)
            .tabBar(this.tabBuilder('推荐', 0))
          TabContent() { DiscoveryPage() }
            .backgroundColor(Color.Transparent)
            .tabBar(this.tabBuilder('发现', 1))
          TabContent() { OnlinePage() }
            .backgroundColor(Color.Transparent)
            .tabBar(this.tabBuilder('在线', 2))
          TabContent() { MyMusicPage() }
            .backgroundColor(Color.Transparent)
            .tabBar(this.tabBuilder('我的', 3))
        }
        .barBackgroundColor(Theme.bg)
        .backgroundColor(Color.Transparent)
        .layoutWeight(1)

        MiniPlayer()
      }.width('100%').height('100%')
    }.width('100%').height('100%')
  }
}
