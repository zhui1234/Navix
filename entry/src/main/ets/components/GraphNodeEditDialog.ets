import { NavixStore, navixStore } from '../store/NavixStore'

const graphNodeColors: string[] = ['#007AFF', '#0A84FF', '#4CAF50', '#F44336', '#FF9800', '#9C27B0', '#00BCD4', '#FFFFFF', '#1A1A1A']

@ComponentV2
export struct GraphNodeEditDialog {
  @Local store: NavixStore = navixStore

  withAlpha(color: string, alphaHex: string): string {
    const hex = color.startsWith('#') ? color.slice(1) : color
    if (hex.length === 6) {
      return `#${alphaHex}${hex}`
    }
    return color
  }

  @Builder
  ColorSwatch(color: string) {
    Column()
      .width(24)
      .height(24)
      .borderRadius(4)
      .backgroundColor(color)
      .border({
        width: 1,
        color: this.store.graphEditColor === color ? this.store.getColor('navix_accent_highlight') : this.store.getColor('navix_border_color')
      })
      .onClick(() => {
        this.store.graphEditColor = color
      })
  }

  build() {
    if (this.store.graphEditDialogOpen) {
      Stack() {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.withAlpha('#000000', this.store.theme === 'light' ? '22' : '55'))
          .onClick(() => {
            this.store.closeGraphEditDialog()
          })

        Column({ space: 12 }) {
          Row() {
            Text(`编辑节点 ${this.store.graphEditTargetId}`)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.store.getColor('navix_text_primary'))
            Blank()
            SymbolGlyph($r('sys.symbol.xmark'))
              .fontSize(16)
              .fontColor([this.store.getColor('navix_icon_color')])
              .onClick(() => {
                this.store.closeGraphEditDialog()
              })
          }
          .width('100%')

          Column({ space: 4 }) {
            Text('标签')
              .fontSize(11)
              .fontColor(this.store.getColor('navix_text_secondary'))
              .width('100%')

            TextInput({ placeholder: '节点标签', text: this.store.graphEditLabelText })
              .fontSize(12)
              .fontColor(this.store.getColor('navix_text_primary'))
              .caretColor(this.store.getColor('navix_accent_highlight'))
              .width('100%')
              .height(32)
              .backgroundColor(this.store.getColor('navix_bg_canvas'))
              .border({ width: 1, color: this.store.getColor('navix_border_color') })
              .borderRadius(6)
              .padding({ left: 8, right: 8 })
              .onChange((value: string) => {
                this.store.graphEditLabelText = value
              })
          }
          .width('100%')

          Column({ space: 4 }) {
            Text('颜色')
              .fontSize(11)
              .fontColor(this.store.getColor('navix_text_secondary'))
              .width('100%')

            Row({ space: 6 }) {
              ForEach(graphNodeColors.slice(0, 5), (color: string) => {
                this.ColorSwatch(color)
              })
            }
            .width('100%')

            Row({ space: 6 }) {
              ForEach(graphNodeColors.slice(5), (color: string) => {
                this.ColorSwatch(color)
              })
            }
            .width('100%')
          }
          .width('100%')

          Column({ space: 4 }) {
            Text('大小')
              .fontSize(11)
              .fontColor(this.store.getColor('navix_text_secondary'))
              .width('100%')

            Row({ space: 6 }) {
              Slider({ value: this.store.graphEditSize, min: 2, max: 20, step: 1 })
                .layoutWeight(1)
                .onChange((value: number) => {
                  this.store.graphEditSize = Math.round(value)
                })

              Text(`${this.store.graphEditSize}px`)
                .fontSize(11)
                .fontColor(this.store.getColor('navix_text_secondary'))
                .width(44)
                .textAlign(TextAlign.End)
            }
            .width('100%')
          }
          .width('100%')

          Row({ space: 8 }) {
            Text('取消')
              .fontSize(13)
              .fontColor(this.store.getColor('navix_text_primary'))
              .layoutWeight(1)
              .height(34)
              .textAlign(TextAlign.Center)
              .borderRadius(6)
              .border({ width: 1, color: this.store.getColor('navix_border_color') })
              .backgroundColor(this.store.getColor('navix_bg_canvas'))
              .onClick(() => {
                this.store.closeGraphEditDialog()
              })

            Text('应用')
              .fontSize(13)
              .fontColor(this.store.getColor('navix_text_primary'))
              .layoutWeight(1)
              .height(34)
              .textAlign(TextAlign.Center)
              .borderRadius(6)
              .backgroundColor(this.withAlpha(this.store.getColor('navix_accent_highlight'), '22'))
              .border({ width: 1, color: this.store.getColor('navix_accent_highlight') })
              .onClick(() => {
                this.store.applyGraphEditDialog()
              })
          }
          .width('100%')
        }
        .width(320)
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

