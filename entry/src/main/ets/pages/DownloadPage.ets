import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { Theme } from '../utils/Theme';
import router from '@ohos.router';

interface DownloadItem {
  name: string;
  path: string;
  size: number;
  time: number;
}

@Entry
@Component
export struct DownloadPage {
  @State downloads: DownloadItem[] = [];
  @State loading: boolean = true;

  aboutToAppear() {
    this.loadDownloads();
  }

  async loadDownloads() {
    this.loading = true;
    let ctx = getContext(this) as common.UIAbilityContext;
    let dir = ctx.filesDir + '/downloads';
    let items: DownloadItem[] = [];
    try {
      let exist = fileIo.accessSync(dir);
      if (exist) {
        let files = fileIo.listFileSync(dir);
        for (let f of files) {
          let fp = dir + '/' + f;
          let stat = fileIo.statSync(fp);
          items.push({ name: f, path: fp, size: stat.size, time: stat.mtime });
        }
        items.sort((a, b) => b.time - a.time);
      }
    } catch (_) {}
    this.downloads = items;
    this.loading = false;
  }

  formatSize(bytes: number): string {
    if (bytes < 1024) return bytes + ' B';
    if (bytes < 1048576) return (bytes / 1024).toFixed(1) + ' KB';
    return (bytes / 1048576).toFixed(1) + ' MB';
  }

  formatTime(ts: number): string {
    let d = new Date(ts);
    return `${d.getFullYear()}-${(d.getMonth()+1).toString().padStart(2,'0')}-${d.getDate().toString().padStart(2,'0')} ${d.getHours().toString().padStart(2,'0')}:${d.getMinutes().toString().padStart(2,'0')}`;
  }

  build() {
    Column() {
      Row() {
        Text('下载管理').fontSize(18).fontWeight(FontWeight.Bold).fontColor(Theme.text)
        Blank()
        Text('刷新').fontSize(12).fontColor(Theme.accent).onClick(() => this.loadDownloads())
      }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 4 })

      if (this.loading) {
        Column() {
          LoadingProgress().color(Theme.accent).width(36).height(36)
        }.layoutWeight(1).justifyContent(FlexAlign.Center)
      } else if (this.downloads.length === 0) {
        Column() {
          Text('暂无下载').fontSize(14).fontColor(Theme.textSec)
          Text('在「在线曲库」或「在线」页下载歌曲').fontSize(12).fontColor(Theme.textMuted).margin({ top: 4 })
        }.layoutWeight(1).justifyContent(FlexAlign.Center)
      } else {
        Row() {
          Text(`共 ${this.downloads.length} 个文件`).fontSize(11).fontColor(Theme.textSec)
          Blank()
        }.width('100%').padding({ left: 16, right: 16, top: 4, bottom: 2 })

        List() {
          ForEach(this.downloads, (item: DownloadItem) => {
            ListItem() {
              Row() {
                Column() {
                  Text(item.name).fontSize(13).fontColor(Theme.text).maxLines(1)
                  Row() {
                    Text(this.formatSize(item.size)).fontSize(10).fontColor(Theme.textSec)
                    Text('  ' + this.formatTime(item.time)).fontSize(10).fontColor(Theme.textSec)
                  }.margin({ top: 2 })
                }.layoutWeight(1).alignItems(HorizontalAlign.Start)

                Button() { Text('删除').fontSize(11).fontColor('#ff4757') }
                  .height(28).backgroundColor(Color.Transparent).borderRadius(6)
                  .onClick(() => {
                    try {
                      fileIo.unlinkSync(item.path);
                      this.loadDownloads();
                    } catch (_) {}
                  })
              }.padding({ left: 16, right: 16, top: 10, bottom: 10 })
                .borderRadius(8)
            }
          })
        }.layoutWeight(1)
      }
    }.width('100%').height('100%').backgroundColor(Theme.bg)
  }
}
