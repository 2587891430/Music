import { Music, Playlist } from '../models/MusicModel';
import { getMockNewSongs, getMockPlaylists } from '../data/MockData';
import { MusicDataService } from '../data/MusicDataService';
import { AudioPlayerManager } from '../managers/AudioPlayerManager';
import { getCoverResource, isUrlCover } from '../utils/ImageHelper';
import { Theme } from '../utils/Theme';
import { fetchSongs, fetchPlaylists, downloadSong, getServerUrl } from '../services/OnlineMusicService';
import { promptAction } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import router from '@ohos.router';
import { AddToPlaylistDialog } from './AddToPlaylistDialog';

@Component
export struct DiscoveryPage {
  @State newSongs: Music[] = [];
  @State hotPlaylists: Playlist[] = [];
  @State onlineSongs: Music[] = [];
  @State serverPlaylists: Playlist[] = [];
  @State coverIndices: number[] = [];
  @State favoriteIds: number[] = [];
  @StorageLink('playerManager') playerManager: AudioPlayerManager = new AudioPlayerManager();
  private checkInterval: number = -1;

  private randomCovers(count: number): number[] {
    let r: number[] = [];
    for (let i = 0; i < count; i++) r.push(Math.floor(Math.random() * 17) + 1);
    return r;
  }

  private coverRes(index: number): Resource {
    let n = index < 10 ? '0' + index : '' + index;
    return $r('app.media.cover_' + n);
  }

  aboutToAppear() {
    this.favoriteIds = this.playerManager.favoriteSongs.map(s => s.id);
    let svc = MusicDataService.getInstance();
    if (svc.isReady) {
      svc.getAllSongs().then((s: Music[]) => { this.newSongs = s.slice(0, 10); });
      svc.getAllPlaylists().then((p: Playlist[]) => { this.hotPlaylists = p.slice(0, 6); });
    } else {
      this.newSongs = getMockNewSongs(); this.hotPlaylists = getMockPlaylists().slice(0, 6);
      this.checkInterval = setInterval(() => {
        if (svc.isReady) {
          clearInterval(this.checkInterval); this.checkInterval = -1;
          svc.getAllSongs().then((s: Music[]) => { this.newSongs = s.slice(0, 10); });
          svc.getAllPlaylists().then((p: Playlist[]) => { this.hotPlaylists = p.slice(0, 6); });
        }
      }, 500);
    }
    this.coverIndices = this.randomCovers(6);
    this.loadOnlineSongs();
    this.loadServerPlaylists();
  }

  async loadOnlineSongs() {
    let list = await fetchSongs();
    this.onlineSongs = list.slice(0, 10);
  }

  async loadServerPlaylists() {
    let data = await fetchPlaylists() as Record<string, Object>[];
    let list: Playlist[] = [];
    for (let d of data) {
      let pl = new Playlist();
      pl.id = (d as Record<string, Object>)['id'] as number || 0;
      pl.name = (d as Record<string, Object>)['name'] as string || '';
      pl.songCount = (d as Record<string, Object>)['songCount'] as number || 0;
      let rawSongs = (d as Record<string, Object>)['songs'] as Object[] || [];
      pl.songs = rawSongs.map((rs: Object, i: number) => {
        let rm = rs as Record<string, Object>;
        let m = new Music();
        m.id = rm['id'] as number || 0;
        m.title = rm['title'] as string || '';
        m.artist = rm['artist'] as string || '';
        m.cover = rm['cover'] as string || '';
        m.cover = m.cover.startsWith('/api/') ? `${getServerUrl()}${m.cover}` : m.cover;
        m.duration = rm['duration'] as number || 0;
        m.url = rm['url'] as string || '';
        if (m.url.startsWith('/api/')) m.url = `${getServerUrl()}${m.url}`;
        return m;
      });
      list.push(pl);
    }
    this.serverPlaylists = list.slice(0, 6);
  }

  isFavorite(id: number): boolean {
    return this.favoriteIds.indexOf(id) >= 0;
  }

  toggleFavorite(music: Music) {
    if (this.isFavorite(music.id)) this.playerManager.removeFavorite(music);
    else this.playerManager.addFavorite(music);
    this.favoriteIds = this.playerManager.favoriteSongs.map(s => s.id);
  }

  isAlreadyDownloaded(music: Music): boolean {
    if (!music.url.startsWith('http')) return true;
    try {
      let ctx = getContext(this) as common.UIAbilityContext;
      let fileName = `${music.id}_${music.title.replace(/[^\w\u4e00-\u9fff]/g, '_')}.mp3`;
      return fileIo.accessSync(ctx.filesDir + '/downloads/' + fileName);
    } catch (_) { return false; }
  }

  async doDownload(music: Music) {
    if (this.isAlreadyDownloaded(music)) {
      promptAction.showDialog({ title: '提示', message: '该歌曲已下载到本地', buttons: [{ text: '知道了', color: Theme.accent }] });
      return;
    }
    let ctx = getContext(this) as common.UIAbilityContext;
    let dir = ctx.filesDir + '/downloads';
    let path = await downloadSong(ctx, music, dir);
    if (path) {
      promptAction.showDialog({ title: '下载完成', message: `已保存到本地`, buttons: [{ text: '知道了', color: Theme.accent }] });
    } else {
      promptAction.showDialog({ title: '下载失败', message: '请检查网络连接', buttons: [{ text: '知道了', color: Theme.accent }] });
    }
  }

  aboutToDisappear() { if (this.checkInterval !== -1) { clearInterval(this.checkInterval); this.checkInterval = -1; } }

  build() {
    Scroll() {
      Column() {
        Row() {
          Column() {
            Text('发现').fontSize(20).fontWeight(FontWeight.Bold).fontColor(Theme.text)
            Text('探索好音乐').fontSize(11).fontColor(Theme.textSec).margin({ top: 2 })
          }; Blank()
        }.width('100%').padding({ left: 16, right: 16, top: 6, bottom: 2 })

        Row() {
          Image($r('app.media.ic_search')).width(14).height(14).opacity(0.4)
          Text(' 搜索歌曲、歌手').fontSize(13).fontColor(Theme.textSec)
        }.backgroundColor(Theme.card).borderRadius(20).padding({ left: 14, right: 14, top: 10, bottom: 10 }).width('100%')
          .onClick(() => { try { router.pushUrl({ url: 'pages/SearchPage' }); } catch (e) {} })

        Row() {
          Text('在线曲库').fontSize(16).fontWeight(FontWeight.Bold).fontColor(Theme.text)
          Blank()
          Text(getServerUrl().replace(/^https?:\/\//, '')).fontColor(Theme.accent).fontSize(11).maxLines(1)
        }.width('100%').padding({ left: 12, right: 12, top: 14, bottom: 4 })

        if (this.onlineSongs.length > 0) {
          Scroll() {
            Row() {
              ForEach(this.onlineSongs, (song: Music) => {
                this.OnlineSongCard(song)
              })
            }.padding({ left: 12 })
          }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).height(170)
        } else {
          Row() {
            Text('未连接到服务器').fontSize(12).fontColor(Theme.textMuted)
            Text(' 去设置').fontSize(12).fontColor(Theme.accent)
              .onClick(() => { try { router.pushUrl({ url: 'pages/OnlinePage' }); } catch (e) {} })
          }.width('100%').padding({ left: 12, right: 12, top: 6, bottom: 6 })
        }

        if (this.serverPlaylists.length > 0) {
          Row() {
            Text('服务器推荐').fontSize(16).fontWeight(FontWeight.Bold).fontColor(Theme.text)
            Blank()
          }.width('100%').padding({ left: 12, right: 12, top: 14, bottom: 4 })

          Grid() {
            ForEach(this.serverPlaylists, (pl: Playlist, index?: number) => {
              GridItem() {
                Column() {
                  if (pl.songs.length > 0 && isUrlCover(pl.songs[0].cover)) {
                    Image(pl.songs[0].cover).width('100%').aspectRatio(1).borderRadius(10)
                  } else {
                    Image(this.coverRes(this.coverIndices[index || 0])).width('100%').aspectRatio(1).borderRadius(10)
                  }
                  Text(pl.name).fontSize(12).fontColor(Theme.text).maxLines(1).margin({ top: 6 })
                  Text(`${pl.songCount} 首`).fontSize(10).fontColor(Theme.textSec).maxLines(1)
                }.width('100%')
                  .onClick(() => { try { router.pushUrl({ url: 'pages/PlaylistDetailPage', params: { playlist: pl } }); } catch (e) {} })
              }
            })
          }.columnsTemplate('1fr 1fr 1fr').columnsGap(10).rowsGap(14).padding({ left: 12, right: 12, top: 0, bottom: 12 })
        }

        Row() {
          Text('新歌首发').fontSize(16).fontWeight(FontWeight.Bold).fontColor(Theme.text)
          Blank(); Text('更多').fontColor(Theme.textSec).fontSize(11)
        }.width('100%').padding({ left: 12, right: 12, top: 14, bottom: 4 })

        Scroll() {
          Row() {
            ForEach(this.newSongs, (song: Music) => {
              this.SongCard(song)
            })
          }.padding({ left: 12 })
        }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).height(170)

        Row() {
          Text('热门推荐').fontSize(16).fontWeight(FontWeight.Bold).fontColor(Theme.text)
          Blank()
        }.width('100%').padding({ left: 12, right: 12, top: 14, bottom: 4 })

        Grid() {
          ForEach(this.hotPlaylists, (pl: Playlist, index?: number) => {
            GridItem() {
              Column() {
                Image(this.coverRes(this.coverIndices[index || 0]))
                  .width('100%').aspectRatio(1).borderRadius(10)
                Text(pl.name).fontSize(12).fontColor(Theme.text).maxLines(1).margin({ top: 6 })
              }.width('100%')
                .onClick(() => { try { router.pushUrl({ url: 'pages/PlaylistDetailPage', params: { playlist: pl } }); } catch (e) {} })
            }
          })
        }.columnsTemplate('1fr 1fr 1fr').columnsGap(10).rowsGap(14).padding({ left: 12, right: 12, bottom: 12 })
      }.width('100%')
    }.width('100%').height('100%')
  }

  @Builder SongCard(song: Music) {
    Column() {
      Stack() {
        if (isUrlCover(song.cover)) {
          Image(song.cover).width(100).height(100).borderRadius(10)
            .shadow({ radius: 10, color: '#20000000', offsetY: 4 })
        } else {
          Image(getCoverResource(song.cover)).width(100).height(100).borderRadius(10)
            .shadow({ radius: 10, color: '#20000000', offsetY: 4 })
        }
        Row() {
          Column() {
            Image(this.isFavorite(song.id) ? $r('app.media.ic_heart') : $r('app.media.ic_heart_outline'))
              .width(14).height(14)
          }.width(26).height(26).borderRadius(13).backgroundColor('#80000000')
            .onClick(() => this.toggleFavorite(song))
          Blank()
          Column() {
            Image($r('app.media.ic_playlist')).width(14).height(14).opacity(0.8)
          }.width(26).height(26).borderRadius(13).backgroundColor('#80000000').margin({ left: 4 })
            .onClick(() => {
              let ctrl = new CustomDialogController({
                builder: AddToPlaylistDialog({ playerManager: this.playerManager, songId: song.id }),
                autoCancel: true, alignment: DialogAlignment.Center, customStyle: true
              });
              ctrl.open();
            })
          if (song.url.startsWith('http')) {
            Column() {
              Image($r('app.media.ic_download')).width(14).height(14).opacity(0.8)
            }.width(26).height(26).borderRadius(13).backgroundColor('#80000000').margin({ left: 4 })
              .onClick(() => { this.doDownload(song); })
          } else {
            Text('✓').fontSize(13).fontColor('#66ffffff').margin({ left: 4 })
          }
        }.position({ bottom: 4, left: 4, right: 4 }).height(26)
      }.width(100).height(100)
      Text(song.title).fontSize(12).fontColor(Theme.text).maxLines(1).width(100).margin({ top: 6 })
      Text(song.artist).fontSize(10).fontColor(Theme.textSec).maxLines(1).width(100)
    }.margin({ right: 12 })
      .onClick(() => { this.playerManager.setPlaylist(this.newSongs, this.newSongs.indexOf(song)); try { router.pushUrl({ url: 'pages/PlayerPage' }); } catch (e) {} })
  }

  @Builder OnlineSongCard(song: Music) {
    Column() {
      Stack() {
        if (isUrlCover(song.cover)) {
          Image(song.cover).width(100).height(100).borderRadius(10)
            .shadow({ radius: 10, color: '#20000000', offsetY: 4 })
        } else {
          Image(getCoverResource(song.cover)).width(100).height(100).borderRadius(10)
            .shadow({ radius: 10, color: '#20000000', offsetY: 4 })
        }
        Row() {
          Column() {
            Image(this.isFavorite(song.id) ? $r('app.media.ic_heart') : $r('app.media.ic_heart_outline'))
              .width(14).height(14)
          }.width(26).height(26).borderRadius(13).backgroundColor('#80000000')
            .onClick(() => this.toggleFavorite(song))
          Blank()
          Column() {
            Image($r('app.media.ic_playlist')).width(14).height(14).opacity(0.8)
          }.width(26).height(26).borderRadius(13).backgroundColor('#80000000').margin({ left: 4 })
            .onClick(() => {
              let ctrl = new CustomDialogController({
                builder: AddToPlaylistDialog({ playerManager: this.playerManager, songId: song.id }),
                autoCancel: true, alignment: DialogAlignment.Center, customStyle: true
              });
              ctrl.open();
            })
          if (this.isAlreadyDownloaded(song)) {
            Text('✓').fontSize(13).fontColor('#66ffffff').margin({ left: 4 })
          } else {
            Column() {
              Image($r('app.media.ic_download')).width(14).height(14).opacity(0.8)
            }.width(26).height(26).borderRadius(13).backgroundColor('#80000000').margin({ left: 4 })
              .onClick(() => { this.doDownload(song); })
          }
        }.position({ bottom: 4, left: 4, right: 4 }).height(26)
      }.width(100).height(100)
      Text(song.title).fontSize(12).fontColor(Theme.text).maxLines(1).width(100).margin({ top: 6 })
      Text(song.artist).fontSize(10).fontColor(Theme.textSec).maxLines(1).width(100)
    }.margin({ right: 12 })
      .onClick(() => { this.playerManager.setPlaylist(this.onlineSongs, this.onlineSongs.indexOf(song)); try { router.pushUrl({ url: 'pages/PlayerPage' }); } catch (e) {} })
  }
}
