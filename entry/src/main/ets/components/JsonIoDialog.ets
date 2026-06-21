import { NavixStore, navixStore } from '../store/NavixStore'

@ComponentV2
export struct JsonIoDialog {
  @Local store: NavixStore = navixStore

  withAlpha(color: string, alphaHex: string): string {
    const hex = color.startsWith('#') ? color.slice(1) : color
    if (hex.length === 6) {
      return `#${alphaHex}${hex}`
    }
    return color
  }

  getTitle(): string {
    return this.store.jsonDialogMode === 'export' ? '导出 JSON' : '导入 JSON'
  }

  @Builder
  FileOption(label: string, selected: boolean, onClick: () => void) {
    Row() {
      Text(label)
        .fontSize(12)
        .fontColor(this.store.getColor('navix_text_primary'))
      Blank()
      if (selected) {
        SymbolGlyph($r('sys.symbol.checkmark'))
          .fontSize(14)
          .fontColor([this.store.getColor('navix_accent_highlight')])
      }
    }
    .width('100%')
    .height(32)
    .padding({ left: 10, right: 10 })
    .borderRadius(6)
    .backgroundColor(selected ? this.withAlpha(this.store.getColor('navix_accent_highlight'), '22') : this.store.getColor('navix_bg_canvas'))
    .border({ width: 1, color: this.store.getColor('navix_border_color') })
    .onClick(() => onClick())
  }

  build() {
    if (this.store.jsonDialogOpen) {
      Stack() {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.withAlpha('#000000', this.store.theme === 'light' ? '22' : '55'))
          .onClick(() => {
            this.store.closeJsonDialog()
          })

        Column({ space: 12 }) {
          Row() {
            Text(this.getTitle())
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.store.getColor('navix_text_primary'))
            Blank()
            SymbolGlyph($r('sys.symbol.xmark'))
              .fontSize(16)
              .fontColor([this.store.getColor('navix_icon_color')])
              .onClick(() => {
                this.store.closeJsonDialog()
              })
          }
          .width('100%')

          if (this.store.jsonDialogMode === 'export') {
            Text('长按可选择并复制')
              .fontSize(12)
              .fontColor(this.store.getColor('navix_text_secondary'))
              .width('100%')
            if (this.store.jsonLastSavedPath.length > 0) {
              Text(this.store.jsonLastSavedPath)
                .fontSize(11)
                .fontColor(this.store.getColor('navix_text_secondary'))
                .width('100%')
            }
          } else {
            Text('从已保存文件导入')
              .fontSize(12)
              .fontColor(this.store.getColor('navix_text_secondary'))
              .width('100%')

            if (this.store.jsonSavedFiles.length === 0) {
              Text('当前没有已保存的JSON文件')
                .fontSize(12)
                .fontColor(this.store.getColor('navix_text_secondary'))
                .width('100%')
            } else {
              Column({ space: 6 }) {
                ForEach(this.store.jsonSavedFiles.slice(0, 6), (name: string) => {
                  this.FileOption(name, this.store.jsonSelectedFile === name, () => {
                    this.store.jsonSelectedFile = name
                  })
                }, (name: string) => name)
              }
              .width('100%')
            }
          }

          TextArea({
            text: this.store.jsonDialogText,
            placeholder: this.store.jsonDialogMode === 'import' ? '或在此粘贴 JSON...' : ''
          })
            .fontSize(12)
            .fontColor(this.store.getColor('navix_text_primary'))
            .caretColor(this.store.getColor('navix_accent_highlight'))
            .width('100%')
            .height(320)
            .backgroundColor(this.store.getColor('navix_bg_canvas'))
            .border({ width: 1, color: this.store.getColor('navix_border_color') })
            .borderRadius(6)
            .padding({ left: 8, right: 8, top: 8, bottom: 8 })
            .onChange((value: string) => {
              if (this.store.jsonDialogMode === 'import') {
                this.store.jsonDialogText = value
              }
            })

          Row({ space: 8 }) {
            Text('关闭')
              .fontSize(13)
              .fontColor(this.store.getColor('navix_text_primary'))
              .layoutWeight(1)
              .height(34)
              .textAlign(TextAlign.Center)
              .borderRadius(6)
              .border({ width: 1, color: this.store.getColor('navix_border_color') })
              .backgroundColor(this.store.getColor('navix_bg_canvas'))
              .onClick(() => {
                this.store.closeJsonDialog()
              })

            if (this.store.jsonDialogMode === 'export') {
              Text('保存到文件')
                .fontSize(13)
                .fontColor(this.store.getColor('navix_text_primary'))
                .layoutWeight(1)
                .height(34)
                .textAlign(TextAlign.Center)
                .borderRadius(6)
                .backgroundColor(this.withAlpha(this.store.getColor('navix_accent_highlight'), '22'))
                .border({ width: 1, color: this.store.getColor('navix_accent_highlight') })
                .onClick(() => {
                  this.store.exportSceneToJsonFile()
                })
            } else {
              Text('从文件导入')
                .fontSize(13)
                .fontColor(this.store.getColor('navix_text_primary'))
                .layoutWeight(1)
                .height(34)
                .textAlign(TextAlign.Center)
                .borderRadius(6)
                .backgroundColor(this.withAlpha(this.store.getColor('navix_accent_highlight'), '22'))
                .border({ width: 1, color: this.store.getColor('navix_accent_highlight') })
                .onClick(() => {
                  this.store.importSceneFromSelectedFile()
                })

              Text('导入')
                .fontSize(13)
                .fontColor(this.store.getColor('navix_text_primary'))
                .layoutWeight(1)
                .height(34)
                .textAlign(TextAlign.Center)
                .borderRadius(6)
                .backgroundColor(this.withAlpha(this.store.getColor('navix_accent_highlight'), '22'))
                .border({ width: 1, color: this.store.getColor('navix_accent_highlight') })
                .onClick(() => {
                  this.store.applyJsonImportFromDialog()
                })
            }
          }
          .width('100%')
        }
        .width(420)
        .padding(14)
        .borderRadius(10)
        .backgroundColor(this.store.getColor('navix_bg_panel'))
        .border({ width: 1, color: this.store.getColor('navix_border_color') })
        .shadow({ radius: 18, color: this.withAlpha('#000000', this.store.theme === 'light' ? '22' : '66'), offsetX: 0, offsetY: 8 })
        .onClick(() => {})
      }
      .width('100%')
      .height('100%')
      .alignContent(Alignment.Center)
    }
  }
}
