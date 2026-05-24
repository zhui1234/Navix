import { NavixStore, navixStore } from '../store/NavixStore'
import { KeyCode } from '@kit.InputKit'

function createIndices(count: number): number[] {
  const res: number[] = []
  const n = count > 0 ? Math.trunc(count) : 0
  for (let i = 0; i < n; i++) {
    res.push(i)
  }
  return res
}

@ComponentV2
export struct GraphMatrixDialog {
  @Local store: NavixStore = navixStore
  private hHeaderScroller: Scroller = new Scroller()
  private vHeaderScroller: Scroller = new Scroller()
  private hBodyScroller: Scroller = new Scroller()
  private vBodyScroller: Scroller = new Scroller()
  @Local activeRow: number = 0
  @Local activeCol: number = 0

  private getCellW(): number {
    return 46
  }

  private getCellH(): number {
    return 30
  }

  private getCellGap(): number {
    return 6
  }

  getMatrixIndices(): number[] {
    return createIndices(this.store.graphMatrixN)
  }

  isArrowKeyEvent(event: KeyEvent): boolean {
    return event.keyCode === KeyCode.KEYCODE_DPAD_UP
      || event.keyCode === KeyCode.KEYCODE_DPAD_DOWN
      || event.keyCode === KeyCode.KEYCODE_DPAD_LEFT
      || event.keyCode === KeyCode.KEYCODE_DPAD_RIGHT
  }

  isEnterKeyEvent(event: KeyEvent): boolean {
    if (event.keyCode === KeyCode.KEYCODE_ENTER || event.keyCode === KeyCode.KEYCODE_NUMPAD_ENTER) {
      return true
    }
    if (event.keyCode === 13 || event.keyCode === 10) {
      return true
    }
    return event.keyText === 'Enter' || event.keyText === '\n'
  }

  private getCellId(row: number, col: number): string {
    return `graph_matrix_${row}_${col}`
  }

  private isCellEditable(row: number, col: number): boolean {
    if (row === col) {
      return false
    }
    if (this.store.params.graphEdgeDirection === 'bidirectional' && row > col) {
      return false
    }
    return true
  }

  private focusCell(row: number, col: number): void {
    const n = this.store.graphMatrixN
    if (n <= 0) {
      return
    }
    const rr = row < 0 ? 0 : (row >= n ? n - 1 : row)
    const cc = col < 0 ? 0 : (col >= n ? n - 1 : col)
    this.activeRow = rr
    this.activeCol = cc
    try {
      this.getUIContext().getFocusController().requestFocus(this.getCellId(rr, cc))
    } catch (_err) {
    }
    const x = cc * (this.getCellW() + this.getCellGap())
    const y = rr * (this.getCellH() + this.getCellGap())
    const pad = this.getCellW() + this.getCellGap()
    const tx = Math.max(0, x - pad)
    const ty = Math.max(0, y - pad)
    this.hBodyScroller.scrollTo({ xOffset: tx, yOffset: 0, animation: false })
    this.vBodyScroller.scrollTo({ xOffset: 0, yOffset: ty, animation: false })
    this.hHeaderScroller.scrollTo({ xOffset: tx, yOffset: 0, animation: false })
    this.vHeaderScroller.scrollTo({ xOffset: 0, yOffset: ty, animation: false })
  }

  withAlpha(color: string, alphaHex: string): string {
    const hex = color.startsWith('#') ? color.slice(1) : color
    if (hex.length === 6) {
      return `#${alphaHex}${hex}`
    }
    return color
  }

  @Builder
  MatrixCell(row: number, col: number) {
    if (this.isCellEditable(row, col)) {
      TextInput({ text: this.store.graphMatrixCells[row * this.store.graphMatrixN + col] })
        .fontSize(12)
        .fontColor(this.store.getColor('navix_text_primary'))
        .caretColor(this.store.getColor('navix_accent_highlight'))
        .width(46)
        .height(30)
        .backgroundColor(row === this.activeRow && col === this.activeCol ? this.withAlpha(this.store.getColor('navix_accent_highlight'), this.store.theme === 'light' ? '11' : '22') : this.store.getColor('navix_bg_canvas'))
        .border({
          width: 1,
          color: row === this.activeRow && col === this.activeCol ? this.store.getColor('navix_accent_highlight') : this.store.getColor('navix_border_color')
        })
        .borderRadius(6)
        .textAlign(TextAlign.Center)
        .padding({ left: 4, right: 4 })
        .id(this.getCellId(row, col))
        .onFocus(() => {
          this.activeRow = row
          this.activeCol = col
        })
        .onChange((value: string) => {
          this.store.setGraphMatrixCell(row, col, value)
        })
        .onKeyEvent((event?: KeyEvent) => {
          if (!event) {
            return
          }
          if (event.type !== KeyType.Down) {
            return
          }
          if (this.isEnterKeyEvent(event)) {
            this.store.applyGraphMatrixDialog()
            return
          }
          if (this.isArrowKeyEvent(event)) {
            if (event.keyCode === KeyCode.KEYCODE_DPAD_UP) {
              this.focusCell(row - 1, col)
            } else if (event.keyCode === KeyCode.KEYCODE_DPAD_DOWN) {
              this.focusCell(row + 1, col)
            } else if (event.keyCode === KeyCode.KEYCODE_DPAD_LEFT) {
              this.focusCell(row, col - 1)
            } else if (event.keyCode === KeyCode.KEYCODE_DPAD_RIGHT) {
              this.focusCell(row, col + 1)
            }
          }
        })
    } else {
      Text('')
        .fontSize(12)
        .fontColor(this.store.getColor('navix_text_secondary'))
        .width(46)
        .height(30)
        .textAlign(TextAlign.Center)
        .backgroundColor(row === this.activeRow && col === this.activeCol ? this.withAlpha(this.store.getColor('navix_accent_highlight'), this.store.theme === 'light' ? '0A' : '14') : this.withAlpha(this.store.getColor('navix_border_color'), this.store.theme === 'light' ? '22' : '33'))
        .border({
          width: 1,
          color: row === this.activeRow && col === this.activeCol ? this.store.getColor('navix_accent_highlight') : this.store.getColor('navix_border_color')
        })
        .borderRadius(6)
        .id(this.getCellId(row, col))
        .focusable(true)
        .onFocus(() => {
          this.activeRow = row
          this.activeCol = col
        })
        .onKeyEvent((event?: KeyEvent) => {
          if (!event) {
            return
          }
          if (event.type !== KeyType.Down) {
            return
          }
          if (this.isEnterKeyEvent(event)) {
            this.store.applyGraphMatrixDialog()
            return
          }
          if (this.isArrowKeyEvent(event)) {
            if (event.keyCode === KeyCode.KEYCODE_DPAD_UP) {
              this.focusCell(row - 1, col)
            } else if (event.keyCode === KeyCode.KEYCODE_DPAD_DOWN) {
              this.focusCell(row + 1, col)
            } else if (event.keyCode === KeyCode.KEYCODE_DPAD_LEFT) {
              this.focusCell(row, col - 1)
            } else if (event.keyCode === KeyCode.KEYCODE_DPAD_RIGHT) {
              this.focusCell(row, col + 1)
            }
          }
        })
    }
  }

  build() {
    if (this.store.graphMatrixDialogOpen) {
      Stack() {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.withAlpha('#000000', this.store.theme === 'light' ? '22' : '55'))
          .onClick(() => {
            this.store.closeGraphMatrixDialog()
          })

        Column({ space: 12 }) {
          Row() {
            Text('关系矩阵生成')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.store.getColor('navix_text_primary'))
            Blank()
            SymbolGlyph($r('sys.symbol.xmark'))
              .fontSize(16)
              .fontColor([this.store.getColor('navix_icon_color')])
              .onClick(() => {
                this.store.closeGraphMatrixDialog()
              })
          }
          .width('100%')

          Column({ space: 6 }) {
            Text('节点数')
              .fontSize(11)
              .fontColor(this.store.getColor('navix_text_secondary'))
              .width('100%')

            Row({ space: 8 }) {
              TextInput({ text: `${this.store.graphMatrixN}` })
                .fontSize(12)
                .fontColor(this.store.getColor('navix_text_primary'))
                .caretColor(this.store.getColor('navix_accent_highlight'))
                .width(90)
                .height(32)
                .backgroundColor(this.store.getColor('navix_bg_canvas'))
                .border({ width: 1, color: this.store.getColor('navix_border_color') })
                .borderRadius(6)
                .padding({ left: 8, right: 8 })
                .onChange((value: string) => {
                  this.store.setGraphMatrixNFromText(value)
                })
                .onKeyEvent((event?: KeyEvent) => {
                  if (!event) {
                    return
                  }
                  if (event.type !== KeyType.Down) {
                    return
                  }
                  if (this.isEnterKeyEvent(event)) {
                    const n = this.store.graphMatrixN
                    if (n >= 2) {
                      this.focusCell(0, 1)
                    } else {
                      this.focusCell(0, 0)
                    }
                  }
                })

              Text('(1~50)')
                .fontSize(11)
                .fontColor(this.store.getColor('navix_text_secondary'))
            }
            .width('100%')
          }
          .width('100%')

          Column({ space: 6 }) {
            Text('节点布局')
              .fontSize(11)
              .fontColor(this.store.getColor('navix_text_secondary'))
              .width('100%')

            Row({ space: 8 }) {
              Text('网格')
                .fontSize(12)
                .fontColor(this.store.graphMatrixLayout === 'grid' ? this.store.getColor('navix_text_primary') : this.store.getColor('navix_text_secondary'))
                .height(28)
                .padding({ left: 10, right: 10 })
                .textAlign(TextAlign.Center)
                .borderRadius(6)
                .backgroundColor(this.store.graphMatrixLayout === 'grid'
                  ? this.withAlpha(this.store.getColor('navix_accent_highlight'), '22')
                  : this.store.getColor('navix_bg_canvas'))
                .border({
                  width: 1,
                  color: this.store.graphMatrixLayout === 'grid' ? this.store.getColor('navix_accent_highlight') : this.store.getColor('navix_border_color')
                })
                .onClick(() => {
                  this.store.setGraphMatrixLayout('grid')
                })

              Text('环形')
                .fontSize(12)
                .fontColor(this.store.graphMatrixLayout === 'circle' ? this.store.getColor('navix_text_primary') : this.store.getColor('navix_text_secondary'))
                .height(28)
                .padding({ left: 10, right: 10 })
                .textAlign(TextAlign.Center)
                .borderRadius(6)
                .backgroundColor(this.store.graphMatrixLayout === 'circle'
                  ? this.withAlpha(this.store.getColor('navix_accent_highlight'), '22')
                  : this.store.getColor('navix_bg_canvas'))
                .border({
                  width: 1,
                  color: this.store.graphMatrixLayout === 'circle' ? this.store.getColor('navix_accent_highlight') : this.store.getColor('navix_border_color')
                })
                .onClick(() => {
                  this.store.setGraphMatrixLayout('circle')
                })

              Text('散点')
                .fontSize(12)
                .fontColor(this.store.graphMatrixLayout === 'scatter' ? this.store.getColor('navix_text_primary') : this.store.getColor('navix_text_secondary'))
                .height(28)
                .padding({ left: 10, right: 10 })
                .textAlign(TextAlign.Center)
                .borderRadius(6)
                .backgroundColor(this.store.graphMatrixLayout === 'scatter'
                  ? this.withAlpha(this.store.getColor('navix_accent_highlight'), '22')
                  : this.store.getColor('navix_bg_canvas'))
                .border({
                  width: 1,
                  color: this.store.graphMatrixLayout === 'scatter' ? this.store.getColor('navix_accent_highlight') : this.store.getColor('navix_border_color')
                })
                .onClick(() => {
                  this.store.setGraphMatrixLayout('scatter')
                })
            }
            .width('100%')
          }
          .width('100%')

          Column({ space: 6 }) {
            Text(`行=起点(From)，列=终点(To)。当前：${this.activeRow + 1} → ${this.activeCol + 1}`)
              .fontSize(11)
              .fontColor(this.store.getColor('navix_text_secondary'))
              .width('100%')

            Column({ space: 6 }) {
              Row({ space: 6 }) {
                Stack() {
                  Text('')
                    .fontSize(10)
                    .fontColor(this.store.getColor('navix_text_secondary'))
                    .textAlign(TextAlign.Center)
                }
                .width(46)
                .height(30)
                .borderRadius(6)
                .backgroundColor(this.withAlpha(this.store.getColor('navix_border_color'), this.store.theme === 'light' ? '33' : '44'))
                Scroll(this.hHeaderScroller) {
                  Row({ space: 6 }) {
                    ForEach(this.getMatrixIndices(), (c: number) => {
                      Text(`${c + 1}`)
                        .fontSize(11)
                        .fontColor(c === this.activeCol ? this.store.getColor('navix_text_primary') : this.store.getColor('navix_text_secondary'))
                        .width(46)
                        .height(30)
                        .textAlign(TextAlign.Center)
                        .borderRadius(6)
                        .backgroundColor(c === this.activeCol
                          ? this.withAlpha(this.store.getColor('navix_accent_highlight'), this.store.theme === 'light' ? '22' : '33')
                          : this.withAlpha(this.store.getColor('navix_border_color'), this.store.theme === 'light' ? '33' : '44'))
                    }, (c: number) => `${c}`)
                  }
                  .alignItems(VerticalAlign.Center)
                }
                .scrollable(ScrollDirection.Horizontal)
                .scrollBar(BarState.Off)
                .onDidScroll(() => {
                  const x = this.hHeaderScroller.currentOffset().xOffset
                  this.hBodyScroller.scrollTo({ xOffset: x, yOffset: 0, animation: false })
                })
                .layoutWeight(1)
                .height(30)
              }
              .width('100%')

              Row({ space: 6 }) {
                Scroll(this.vHeaderScroller) {
                  Column({ space: 6 }) {
                    ForEach(this.getMatrixIndices(), (r: number) => {
                      Text(`${r + 1}`)
                        .fontSize(11)
                        .fontColor(r === this.activeRow ? this.store.getColor('navix_text_primary') : this.store.getColor('navix_text_secondary'))
                        .width(46)
                        .height(30)
                        .textAlign(TextAlign.Center)
                        .borderRadius(6)
                        .backgroundColor(r === this.activeRow
                          ? this.withAlpha(this.store.getColor('navix_accent_highlight'), this.store.theme === 'light' ? '22' : '33')
                          : this.withAlpha(this.store.getColor('navix_border_color'), this.store.theme === 'light' ? '33' : '44'))
                    }, (r: number) => `${r}`)
                  }
                  .alignItems(HorizontalAlign.Center)
                }
                .scrollable(ScrollDirection.Vertical)
                .scrollBar(BarState.Off)
                .onDidScroll(() => {
                  const y = this.vHeaderScroller.currentOffset().yOffset
                  this.vBodyScroller.scrollTo({ xOffset: 0, yOffset: y, animation: false })
                })
                .width(46)
                .height(260)

                Scroll(this.hBodyScroller) {
                  Scroll(this.vBodyScroller) {
                    Column({ space: 6 }) {
                      ForEach(this.getMatrixIndices(), (r: number) => {
                        Row({ space: 6 }) {
                          ForEach(this.getMatrixIndices(), (c: number) => {
                            this.MatrixCell(r, c)
                          }, (c: number) => `${c}`)
                        }
                      }, (r: number) => `${r}`)
                    }
                    .alignItems(HorizontalAlign.Start)
                  }
                  .scrollable(ScrollDirection.Vertical)
                  .scrollBar(BarState.On)
                  .onDidScroll(() => {
                    const y = this.vBodyScroller.currentOffset().yOffset
                    this.vHeaderScroller.scrollTo({ xOffset: 0, yOffset: y, animation: false })
                  })
                }
                .scrollable(ScrollDirection.Horizontal)
                .scrollBar(BarState.On)
                .onDidScroll(() => {
                  const x = this.hBodyScroller.currentOffset().xOffset
                  this.hHeaderScroller.scrollTo({ xOffset: x, yOffset: 0, animation: false })
                })
                .layoutWeight(1)
                .height(260)
              }
              .width('100%')
            }
            .width('100%')
            .border({ width: 1, color: this.store.getColor('navix_border_color') })
            .borderRadius(8)
            .padding(8)
            .backgroundColor(this.store.getColor('navix_bg_primary'))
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
                this.store.closeGraphMatrixDialog()
              })

            Text('随机生成')
              .fontSize(13)
              .fontColor(this.store.getColor('navix_text_primary'))
              .layoutWeight(1)
              .height(34)
              .textAlign(TextAlign.Center)
              .borderRadius(6)
              .backgroundColor(this.withAlpha(this.store.getColor('navix_accent_highlight'), '11'))
              .border({ width: 1, color: this.withAlpha(this.store.getColor('navix_accent_highlight'), 'AA') })
              .onClick(() => {
                this.store.randomizeGraphMatrix(9, 0.35)
                this.store.applyGraphMatrixDialog()
              })

            Text('生成')
              .fontSize(13)
              .fontColor(this.store.getColor('navix_text_primary'))
              .layoutWeight(1)
              .height(34)
              .textAlign(TextAlign.Center)
              .borderRadius(6)
              .backgroundColor(this.withAlpha(this.store.getColor('navix_accent_highlight'), '22'))
              .border({ width: 1, color: this.store.getColor('navix_accent_highlight') })
              .onClick(() => {
                this.store.applyGraphMatrixDialog()
              })
          }
          .width('100%')
        }
        .width(380)
        .padding(14)
        .borderRadius(10)
        .backgroundColor(this.store.getColor('navix_bg_panel'))
        .border({ width: 1, color: this.store.getColor('navix_border_color') })
        .shadow({ radius: 18, color: this.withAlpha('#000000', this.store.theme === 'light' ? '22' : '66'), offsetX: 0, offsetY: 8 })
        .onClick(() => {})
        .onAppear(() => {
          this.focusCell(this.activeRow, this.activeCol)
        })
      }
      .width('100%')
      .height('100%')
      .alignContent(Alignment.Center)
    }
  }
}
