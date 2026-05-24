import { NavixStore, navixStore, AlgorithmCompareResult } from '../store/NavixStore'
import { NodeType, ToolType, MapType, AlgorithmSpec, VisualizationMode, GridPos, GraphNode } from '../models/MapTypes'

const MINIMAP_SIZE: number = 120
const MINIMAP_CELLS: number = 40
const SCROLL_BAR_SIZE: number = 10
const MINIMAP_MARGIN: number = 16

interface MinimapViewRect {
  x: number
  y: number
  w: number
  h: number
}

interface MinimapViewportSize {
  vw: number
  vh: number
}

interface GraphMinimapBounds {
  minRow: number
  minCol: number
  maxRow: number
  maxCol: number
}

interface GraphEdgeEndpoints {
  x1: number
  y1: number
  x2: number
  y2: number
}

interface QuadraticControlPoint {
  cx: number
  cy: number
}

interface CanvasPoint {
  x: number
  y: number
}

function createIndices(count: number): number[] {
  const res: number[] = []
  for (let i = 0; i < count; i++) {
    res.push(i)
  }
  return res
}

const MINIMAP_INDICES: number[] = createIndices(MINIMAP_CELLS)

@ComponentV2
export struct MainCanvas {
  @Local store: NavixStore = navixStore
  @Param algorithm: string | null = null
  private horizontalScroller: Scroller = new Scroller()
  private verticalScroller: Scroller = new Scroller()
  private comparePathSettings: RenderingContextSettings = new RenderingContextSettings(true)
  private comparePathContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.comparePathSettings)
  private comparePathCanvasReady: boolean = false
  private comparePathDrawSignature: string = ''
  private graphSettings: RenderingContextSettings = new RenderingContextSettings(true)
  private graphContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.graphSettings)
  private graphCanvasReady: boolean = false
  private graphDrawSignature: string = ''
  @Local private painting: boolean = false
  @Local private lastPaintKey: string = ''
  @Local private graphDragging: boolean = false
  @Local private graphDragCandidate: boolean = false
  @Local private graphDragNodeId: number = -1
  @Local private graphDragStartX: number = 0
  @Local private graphDragStartY: number = 0
  @Local private graphDragMoved: boolean = false
  @Local private graphToggleOnUp: boolean = false
  @Local private graphLinking: boolean = false
  @Local private graphLinkSourceId: number = -1
  @Local private graphLinkPreviewX: number = 0
  @Local private graphLinkPreviewY: number = 0
  @Local private graphLinkHoverNodeId: number = -1
  @Local private graphPanHValue: number = 0
  @Local private graphPanVValue: number = 0
  @Local private graphPanHStartPos: number = 0
  @Local private graphPanVStartPos: number = 0
  @Local private graphPanResetHId: number = -1
  @Local private graphPanResetVId: number = -1
  @Local private canvasWidth: number = 0
  @Local private canvasHeight: number = 0
  @Local private scrollX: number = 0
  @Local private scrollY: number = 0
  @Local private minimapX: number = 0
  @Local private minimapY: number = 0
  @Local private minimapInitialized: boolean = false
  @Local private minimapDragging: boolean = false
  @Local private minimapDragStartX: number = 0
  @Local private minimapDragStartY: number = 0

  getScaledCellSize(): number {
    return Math.round(this.store.params.cellSize * this.store.canvasZoomPercent / 100)
  }

  canEditGrid(): boolean {
    return this.store.viewMode === 'edit'
      && this.store.currentMapType === MapType.GRID
      && this.store.currentTool !== null
      && this.store.currentTool !== ToolType.SELECT
      && this.store.currentTool !== ToolType.RANDOM_OBSTACLE
      && this.algorithm === null
  }

  canEditGraph(): boolean {
    return this.store.viewMode === 'edit'
      && this.store.currentMapType === MapType.GRAPH
      && this.store.currentTool !== null
      && this.store.currentTool !== ToolType.SELECT
      && this.store.currentTool !== ToolType.GRAPH_EDIT
      && this.store.currentTool !== ToolType.GRAPH_PATH
      && this.algorithm === null
  }

  getDisplayNodeType(row: number, col: number, base: NodeType): NodeType {
    if (this.algorithm === null) {
      return base
    }
    return this.store.getCompareNodeType(this.algorithm, row, col, base)
  }

  isCellSelected(row: number, col: number): boolean {
    const s = this.store.selectedCell
    return this.store.currentTool === ToolType.SELECT && this.algorithm === null && s !== null && s.row === row && s.col === col
  }

  getComparePathColors(row: number, col: number, base: NodeType): string[] {
    if (this.algorithm !== null) {
      return []
    }
    if (this.store.compareResults.length === 0) {
      return []
    }
    if (base === NodeType.START || base === NodeType.END || base === NodeType.OBSTACLE) {
      return []
    }
    const id = row * this.store.mapData.cols + col
    const colors: string[] = []
    for (let i = 0; i < this.store.selectedAlgorithms.length; i++) {
      const spec = this.store.selectedAlgorithms[i]
      const result = this.store.getCompareResult(spec.id)
      if (!result) {
        continue
      }
      if (id >= 0 && id < result.pathMask.length && result.pathMask[id]) {
        colors.push(this.store.getAlgorithmPathColor(spec))
      }
    }
    return colors
  }

  @Builder
  ComparePathPolylineOverlay() {
    if (this.shouldShowComparePathPolyline()) {
      Stack() {
        Canvas(this.comparePathContext)
          .width(this.getComparePathCanvasWidth())
          .height(this.getComparePathCanvasHeight())
          .position({ x: 0, y: 0 })
          .hitTestBehavior(HitTestMode.Transparent)
          .onReady(() => {
            this.comparePathCanvasReady = true
            this.comparePathDrawSignature = ''
            this.drawComparePathPolyline()
          })

        ForEach([this.buildComparePathDrawSignature()], (_sig: string) => {
          Text('')
            .width(0)
            .height(0)
            .opacity(0)
            .onAppear(() => {
              this.drawComparePathPolyline()
            })
        }, (sig: string) => sig)
      }
      .width(this.getComparePathCanvasWidth())
      .height(this.getComparePathCanvasHeight())
      .alignContent(Alignment.TopStart)
    }
  }

  shouldShowComparePathPolyline(): boolean {
    return this.algorithm === null
      && this.store.currentMapType === MapType.GRID
      && this.store.visualizationMode === VisualizationMode.NONE
      && this.store.compareResults.length > 0
      && this.store.selectedAlgorithms.length > 0
  }

  private getComparePathCanvasWidth(): number {
    return this.store.mapData.cols * this.getScaledCellSize()
  }

  private getComparePathCanvasHeight(): number {
    return this.store.mapData.rows * this.getScaledCellSize()
  }

  private buildComparePathDrawSignature(): string {
    const cell = this.getScaledCellSize()
    const base = `${this.store.mapData.rows}x${this.store.mapData.cols}-${cell}-${this.store.params.showGridLines ? 1 : 0}-${this.store.params.allowDiagonal ? 1 : 0}`
    const parts: string[] = []
    for (let i = 0; i < this.store.selectedAlgorithms.length; i++) {
      const spec = this.store.selectedAlgorithms[i]
      const r = this.store.getCompareResult(spec.id)
      if (!r || !r.implemented || !r.found) {
        parts.push(`${spec.id}:0`)
        continue
      }
      parts.push(`${spec.id}:${this.hashPathIds(r.pathIds)}:${r.pathIds.length}`)
    }
    return `${base}|${parts.join('|')}`
  }

  private hashPathIds(ids: number[]): number {
    let h = 0
    for (let i = 0; i < ids.length; i++) {
      h = (h * 31 + ids[i]) >>> 0
    }
    return h
  }

  private drawComparePathPolyline(): void {
    if (!this.comparePathCanvasReady) {
      return
    }
    if (!this.shouldShowComparePathPolyline()) {
      return
    }
    const sig = this.buildComparePathDrawSignature()
    if (sig === this.comparePathDrawSignature) {
      return
    }
    this.comparePathDrawSignature = sig

    const cell = this.getScaledCellSize()
    const ctx = this.comparePathContext
    ctx.clearRect(0, 0, ctx.width, ctx.height)

    const specs: AlgorithmSpec[] = []
    const results: AlgorithmCompareResult[] = []
    for (let i = 0; i < this.store.selectedAlgorithms.length; i++) {
      const spec = this.store.selectedAlgorithms[i]
      const result = this.store.getCompareResult(spec.id)
      if (result && result.implemented && result.found && result.pathIds.length >= 2) {
        specs.push(spec)
        results.push(result)
      }
    }

    if (specs.length === 0) {
      return
    }

    const baseWidth = Math.max(2, Math.round(cell * 0.22))
    const spacing = Math.max(3, Math.round(baseWidth * 1.4))
    const centerIndex = (specs.length - 1) / 2

    for (let i = 0; i < specs.length; i++) {
      const spec = specs[i]
      const result = results[i]

      const offset = (i - centerIndex) * spacing
      ctx.beginPath()
      for (let k = 0; k < result.pathIds.length; k++) {
        const id = result.pathIds[k]
        const row = Math.floor(id / this.store.mapData.cols)
        const col = id - row * this.store.mapData.cols
        const x0 = (col + 0.5) * cell
        const y0 = (row + 0.5) * cell

        const prevId = result.pathIds[k > 0 ? k - 1 : 0]
        const nextId = result.pathIds[k < result.pathIds.length - 1 ? k + 1 : result.pathIds.length - 1]

        const pr = Math.floor(prevId / this.store.mapData.cols)
        const pc = prevId - pr * this.store.mapData.cols
        const nr = Math.floor(nextId / this.store.mapData.cols)
        const nc = nextId - nr * this.store.mapData.cols

        const x1 = (nc + 0.5) * cell - (pc + 0.5) * cell
        const y1 = (nr + 0.5) * cell - (pr + 0.5) * cell
        const len = Math.sqrt(x1 * x1 + y1 * y1)
        const nx = len > 1e-6 ? (-y1 / len) : 0
        const ny = len > 1e-6 ? (x1 / len) : 0

        const x = x0 + nx * offset
        const y = y0 + ny * offset

        if (k === 0) {
          ctx.moveTo(x, y)
        } else {
          ctx.lineTo(x, y)
        }
      }
      ctx.lineWidth = baseWidth
      ctx.strokeStyle = this.store.getAlgorithmPathColor(spec)
      ctx.globalAlpha = 0.8
      ctx.lineJoin = 'round'
      ctx.lineCap = 'round'
      ctx.stroke()
      ctx.globalAlpha = 1.0
    }
  }

  private shouldShowGraphCanvas(): boolean {
    return this.store.currentMapType === MapType.GRAPH
  }

  private getGraphCanvasWidth(): number {
    const cell = this.getScaledCellSize()
    const contentW = this.store.graphVisualCols * cell + 1
    const vw = this.canvasWidth > 0 ? Math.max(1, this.canvasWidth - SCROLL_BAR_SIZE) : 1
    return Math.max(contentW, vw)
  }

  private getGraphCanvasHeight(): number {
    const cell = this.getScaledCellSize()
    const contentH = this.store.graphVisualRows * cell + 1
    const vh = this.canvasHeight > 0 ? Math.max(1, this.canvasHeight - SCROLL_BAR_SIZE) : 1
    return Math.max(contentH, vh)
  }

  private buildGraphDrawSignature(): string {
    const cell = this.getScaledCellSize()
    const r = this.store.params.graphNodeRadius
    const nodes = this.store.graphNodes.length
    const edges = this.store.graphEdges.length
    const selectedId = this.store.graphSelectedNodeId
    const startId = this.store.graphStartNodeId
    const endId = this.store.graphEndNodeId
    const compare = this.store.compareVersion
    const vMode = this.store.visualizationMode
    const vStep = this.store.currentStep
    const vAlgo = this.store.visualizationAlgorithmId ? this.store.visualizationAlgorithmId : ''
    const showLabel = this.store.graphSelectedShowLabel ? 1 : 0
    const linking = this.graphLinking ? 1 : 0
    const linkSource = this.graphLinkSourceId
    const linkHover = this.graphLinkHoverNodeId
    const linkX = Math.round(this.graphLinkPreviewX)
    const linkY = Math.round(this.graphLinkPreviewY)
    const colors = `${this.store.params.backgroundColor}|${this.store.params.gridLineColor}`
    const vw = this.canvasWidth > 0 ? Math.max(1, this.canvasWidth - SCROLL_BAR_SIZE) : 1
    const vh = this.canvasHeight > 0 ? Math.max(1, this.canvasHeight - SCROLL_BAR_SIZE) : 1
    return `${this.store.mapVersion}-${this.store.graphVisualRows}x${this.store.graphVisualCols}-${cell}-${r}-${nodes}-${edges}-${selectedId}-${startId}-${endId}-${compare}-${vMode}-${vStep}-${vAlgo}-${showLabel}-${linking}-${linkSource}-${linkHover}-${linkX},${linkY}-${this.store.params.showGridLines ? 1 : 0}-${this.store.theme}-${colors}-${vw}x${vh}-${this.store.params.graphEdgeDirection}`
  }

  private getGraphBackgroundColor(): string {
    if (this.store.theme === 'light') {
      return this.store.params.backgroundColor || '#FFFFFF'
    }
    return this.store.params.backgroundColor || '#1A1A1A'
  }

  private getGraphGridLineColor(): string {
    return this.store.params.gridLineColor || this.store.getColor('navix_grid_line')
  }

  private getGraphNodeRadius(nodeSize: number): number {
    const r = Number.isFinite(nodeSize) && nodeSize > 0 ? nodeSize : this.store.params.graphNodeRadius
    const scaled = Math.round(r * this.store.canvasZoomPercent / 100)
    return Math.max(2, scaled)
  }

  private getGraphEdgeWidth(edgeSize: number): number {
    const w = Number.isFinite(edgeSize) && edgeSize > 0 ? edgeSize : 2
    const scaled = Math.round(w * this.store.canvasZoomPercent / 100)
    return Math.max(1, scaled)
  }

  private drawArrow(ctx: CanvasRenderingContext2D, x1: number, y1: number, x2: number, y2: number, color: string, width: number): void {
    ctx.beginPath()
    ctx.moveTo(x1, y1)
    ctx.lineTo(x2, y2)
    ctx.lineWidth = width
    ctx.strokeStyle = color
    ctx.lineJoin = 'round'
    ctx.lineCap = 'round'
    ctx.stroke()

    const dx = x2 - x1
    const dy = y2 - y1
    const len = Math.sqrt(dx * dx + dy * dy)
    if (len < 1e-6) {
      return
    }
    const ux = dx / len
    const uy = dy / len
    const headLen = Math.max(10, Math.round(width * 6))
    const headW = Math.max(8, Math.round(width * 4))
    const bx = x2 - ux * headLen
    const by = y2 - uy * headLen
    const nx = -uy
    const ny = ux
    const lx = bx + nx * headW
    const ly = by + ny * headW
    const rx = bx - nx * headW
    const ry = by - ny * headW

    ctx.beginPath()
    ctx.moveTo(lx, ly)
    ctx.lineTo(x2, y2)
    ctx.lineTo(rx, ry)
    ctx.lineWidth = width
    ctx.strokeStyle = color
    ctx.lineJoin = 'round'
    ctx.lineCap = 'round'
    ctx.stroke()
  }

  private drawLine(ctx: CanvasRenderingContext2D, x1: number, y1: number, x2: number, y2: number, color: string, width: number): void {
    ctx.beginPath()
    ctx.moveTo(x1, y1)
    ctx.lineTo(x2, y2)
    ctx.lineWidth = width
    ctx.strokeStyle = color
    ctx.lineJoin = 'round'
    ctx.lineCap = 'round'
    ctx.stroke()
  }

  private getQuadraticControlPoint(x1: number, y1: number, x2: number, y2: number, offset: number): QuadraticControlPoint {
    const mx = (x1 + x2) / 2
    const my = (y1 + y2) / 2
    const dx = x2 - x1
    const dy = y2 - y1
    const len = Math.sqrt(dx * dx + dy * dy)
    if (len < 1e-6) {
      const cp: QuadraticControlPoint = { cx: mx, cy: my }
      return cp
    }
    const nx = -dy / len
    const ny = dx / len
    const cp: QuadraticControlPoint = { cx: mx + nx * offset, cy: my + ny * offset }
    return cp
  }

  private getQuadraticMidPoint(x1: number, y1: number, cx: number, cy: number, x2: number, y2: number): CanvasPoint {
    const p: CanvasPoint = { x: (x1 + 2 * cx + x2) / 4, y: (y1 + 2 * cy + y2) / 4 }
    return p
  }

  private drawQuadraticLine(ctx: CanvasRenderingContext2D, x1: number, y1: number, x2: number, y2: number, offset: number, color: string, width: number): void {
    const cp = this.getQuadraticControlPoint(x1, y1, x2, y2, offset)
    ctx.beginPath()
    ctx.moveTo(x1, y1)
    ctx.quadraticCurveTo(cp.cx, cp.cy, x2, y2)
    ctx.lineWidth = width
    ctx.strokeStyle = color
    ctx.lineJoin = 'round'
    ctx.lineCap = 'round'
    ctx.stroke()
  }

  private drawQuadraticArrow(ctx: CanvasRenderingContext2D, x1: number, y1: number, x2: number, y2: number, offset: number, color: string, width: number): void {
    const cp = this.getQuadraticControlPoint(x1, y1, x2, y2, offset)
    ctx.beginPath()
    ctx.moveTo(x1, y1)
    ctx.quadraticCurveTo(cp.cx, cp.cy, x2, y2)
    ctx.lineWidth = width
    ctx.strokeStyle = color
    ctx.lineJoin = 'round'
    ctx.lineCap = 'round'
    ctx.stroke()

    const dx = x2 - cp.cx
    const dy = y2 - cp.cy
    const len = Math.sqrt(dx * dx + dy * dy)
    if (len < 1e-6) {
      return
    }
    const ux = dx / len
    const uy = dy / len
    const headLen = Math.max(10, Math.round(width * 6))
    const headW = Math.max(8, Math.round(width * 4))
    const bx = x2 - ux * headLen
    const by = y2 - uy * headLen
    const nx = -uy
    const ny = ux
    const lx = bx + nx * headW
    const ly = by + ny * headW
    const rx = bx - nx * headW
    const ry = by - ny * headW

    ctx.beginPath()
    ctx.moveTo(lx, ly)
    ctx.lineTo(x2, y2)
    ctx.lineTo(rx, ry)
    ctx.lineWidth = width
    ctx.strokeStyle = color
    ctx.lineJoin = 'round'
    ctx.lineCap = 'round'
    ctx.stroke()
  }

  private computeGraphEdgeEndpoints(source: GraphNode, target: GraphNode, cell: number): GraphEdgeEndpoints {
    const x1 = source.position.col * cell
    const y1 = source.position.row * cell
    const x2 = target.position.col * cell
    const y2 = target.position.row * cell
    const dx = x2 - x1
    const dy = y2 - y1
    const len = Math.sqrt(dx * dx + dy * dy)
    const pts: GraphEdgeEndpoints = { x1: x1, y1: y1, x2: x2, y2: y2 }
    if (len < 1e-6) {
      return pts
    }
    const gap = Math.max(2, Math.round(2 * this.store.canvasZoomPercent / 100))
    const sr = this.getGraphNodeRadius(source.size) + gap
    const tr = this.getGraphNodeRadius(target.size) + gap
    if (len <= sr + tr + 2) {
      return pts
    }
    const ux = dx / len
    const uy = dy / len
    pts.x1 = x1 + ux * sr
    pts.y1 = y1 + uy * sr
    pts.x2 = x2 - ux * tr
    pts.y2 = y2 - uy * tr
    return pts
  }

  private computeGraphPreviewEndpoints(source: GraphNode, x2: number, y2: number, cell: number): GraphEdgeEndpoints {
    const x1 = source.position.col * cell
    const y1 = source.position.row * cell
    const dx = x2 - x1
    const dy = y2 - y1
    const len = Math.sqrt(dx * dx + dy * dy)
    const pts: GraphEdgeEndpoints = { x1: x1, y1: y1, x2: x2, y2: y2 }
    if (len < 1e-6) {
      return pts
    }
    const gap = Math.max(2, Math.round(2 * this.store.canvasZoomPercent / 100))
    const sr = this.getGraphNodeRadius(source.size) + gap
    if (len <= sr + 2) {
      return pts
    }
    const ux = dx / len
    const uy = dy / len
    pts.x1 = x1 + ux * sr
    pts.y1 = y1 + uy * sr
    return pts
  }

  private drawGraphCanvas(): void {
    if (!this.graphCanvasReady) {
      return
    }
    if (!this.shouldShowGraphCanvas()) {
      return
    }
    const sig = this.buildGraphDrawSignature()
    if (sig === this.graphDrawSignature) {
      return
    }
    this.graphDrawSignature = sig

    const cell = this.getScaledCellSize()
    const ctx = this.graphContext
    ctx.clearRect(0, 0, ctx.width, ctx.height)

    ctx.fillStyle = this.getGraphBackgroundColor()
    ctx.fillRect(0, 0, ctx.width, ctx.height)

    if (this.store.params.showGridLines) {
      const maxCols = Math.ceil(ctx.width / cell)
      const maxRows = Math.ceil(ctx.height / cell)
      ctx.beginPath()
      for (let c = 0; c <= maxCols; c++) {
        const x = c * cell + 0.5
        ctx.moveTo(x, 0)
        ctx.lineTo(x, ctx.height)
      }
      for (let r = 0; r <= maxRows; r++) {
        const y = r * cell + 0.5
        ctx.moveTo(0, y)
        ctx.lineTo(ctx.width, y)
      }
      ctx.lineWidth = 1
      ctx.strokeStyle = this.getGraphGridLineColor()
      ctx.stroke()
    }

    if (this.store.graphEdges.length > 0) {
      const directed = this.store.params.graphEdgeDirection === 'directed'
      const pairSet: Set<string> = new Set<string>()
      if (directed) {
        for (let i = 0; i < this.store.graphEdges.length; i++) {
          const e = this.store.graphEdges[i]
          pairSet.add(`${e.sourceId}_${e.targetId}`)
        }
      }
      for (let i = 0; i < this.store.graphEdges.length; i++) {
        const e = this.store.graphEdges[i]
        const s = this.store.getGraphNodeById(e.sourceId)
        const t = this.store.getGraphNodeById(e.targetId)
        if (!s || !t) {
          continue
        }
        const pts = this.computeGraphEdgeEndpoints(s, t, cell)
        const w = this.getGraphEdgeWidth(e.size)
        const c = e.color && e.color.length > 0 ? e.color : this.store.getDefaultGraphEdgeColor()
        let curved = false
        let mx = (pts.x1 + pts.x2) / 2
        let my = (pts.y1 + pts.y2) / 2
        if (directed && pairSet.has(`${e.targetId}_${e.sourceId}`) && e.sourceId !== e.targetId) {
          const sign = e.sourceId < e.targetId ? 1 : -1
          const curve = sign * Math.max(10, Math.round(10 * this.store.canvasZoomPercent / 100))
          this.drawQuadraticArrow(ctx, pts.x1, pts.y1, pts.x2, pts.y2, curve, c, w)
          const cp = this.getQuadraticControlPoint(pts.x1, pts.y1, pts.x2, pts.y2, curve)
          const mid = this.getQuadraticMidPoint(pts.x1, pts.y1, cp.cx, cp.cy, pts.x2, pts.y2)
          mx = mid.x
          my = mid.y
          curved = true
        } else if (this.store.params.graphEdgeDirection === 'bidirectional') {
          this.drawLine(ctx, pts.x1, pts.y1, pts.x2, pts.y2, c, w)
        } else {
          this.drawArrow(ctx, pts.x1, pts.y1, pts.x2, pts.y2, c, w)
        }
        const hasLabel = e.label && e.label.trim().length > 0
        const hasWeight = Number.isFinite(e.weight) && e.weight > 0
        if (hasLabel || hasWeight) {
          if (!curved) {
            mx = (pts.x1 + pts.x2) / 2
            my = (pts.y1 + pts.y2) / 2
          }
          ctx.fillStyle = this.store.getColor('navix_text_primary')
          if (hasLabel && hasWeight) {
            ctx.font = `11px sans-serif`
            ctx.fillText(e.label, mx + 6, my - 10)
            ctx.fillText(`${e.weight}`, mx + 6, my + 12)
          } else if (hasLabel) {
            ctx.font = `12px sans-serif`
            ctx.fillText(e.label, mx + 6, my - 6)
          } else {
            ctx.font = `12px sans-serif`
            ctx.fillText(`${e.weight}`, mx + 6, my - 6)
          }
        }
      }
    }

    if (this.store.visualizationMode === VisualizationMode.NONE && this.store.compareResults.length > 0) {
      const baseW = Math.max(2, this.getGraphEdgeWidth(4))
      const offsetStep = baseW + Math.max(6, Math.round(6 * this.store.canvasZoomPercent / 100))
      const baseOffset = this.store.compareResults.length > 1 ? (this.store.compareResults.length - 1) / 2 : 0
      for (let i = 0; i < this.store.compareResults.length; i++) {
        const r = this.store.compareResults[i]
        if (!r.implemented || r.graphPathIds.length <= 1) {
          continue
        }
        const spec = this.store.getAlgorithmSpecById(r.algoId)
        const cc = spec ? this.store.getAlgorithmPathColor(spec) : this.store.getColor('navix_accent_highlight')
        const ww = baseW
        const off = offsetStep * (i - baseOffset)
        for (let k = 0; k + 1 < r.graphPathIds.length; k++) {
          const a = this.store.getGraphNodeById(r.graphPathIds[k])
          const b = this.store.getGraphNodeById(r.graphPathIds[k + 1])
          if (!a || !b) {
            continue
          }
          const pts = this.computeGraphEdgeEndpoints(a, b, cell)
          const curve = off * 0.85
          if (this.store.params.graphEdgeDirection === 'bidirectional') {
            if (Math.abs(curve) > 0.5) {
              this.drawQuadraticLine(ctx, pts.x1, pts.y1, pts.x2, pts.y2, curve, cc, ww)
            } else {
              this.drawLine(ctx, pts.x1, pts.y1, pts.x2, pts.y2, cc, ww)
            }
          } else {
            if (Math.abs(curve) > 0.5) {
              this.drawQuadraticArrow(ctx, pts.x1, pts.y1, pts.x2, pts.y2, curve, cc, ww)
            } else {
              this.drawArrow(ctx, pts.x1, pts.y1, pts.x2, pts.y2, cc, ww)
            }
          }
        }
      }
    }

    if (this.graphLinking && this.graphLinkSourceId > 0) {
      const s = this.store.getGraphNodeById(this.graphLinkSourceId)
      if (s) {
        const pts = this.computeGraphPreviewEndpoints(s, this.graphLinkPreviewX, this.graphLinkPreviewY, cell)
        const c = this.store.getDefaultGraphEdgeColor()
        const w = this.getGraphEdgeWidth(2)
        if (this.store.params.graphEdgeDirection === 'bidirectional') {
          this.drawLine(ctx, pts.x1, pts.y1, pts.x2, pts.y2, c, w)
        } else {
          this.drawArrow(ctx, pts.x1, pts.y1, pts.x2, pts.y2, c, w)
        }
      }
    }

    if (this.store.graphNodes.length > 0) {
      const showVis = this.store.visualizationMode !== VisualizationMode.NONE && this.store.visualizationAlgorithmId !== null
      const isLast = showVis && this.store.searchSteps.length > 0 && this.store.currentStep >= this.store.searchSteps.length - 1
      for (let i = 0; i < this.store.graphNodes.length; i++) {
        const p = this.store.graphNodes[i]
        const x = p.position.col * cell
        const y = p.position.row * cell
        const selected = p.id === this.store.graphSelectedNodeId
        const isStart = p.id === this.store.graphStartNodeId
        const isEnd = p.id === this.store.graphEndNodeId
        const radius = this.getGraphNodeRadius(p.size)
        const drawR = radius
        const selectedR = radius + 2
        if (showVis) {
          if (isLast && this.store.visualizationFound && p.id >= 0 && p.id < this.store.visualizationPathMask.length && this.store.visualizationPathMask[p.id]) {
            const c = this.withAlpha(this.store.getColor('navix_node_path'), this.store.theme === 'light' ? '88' : 'AA')
            ctx.beginPath()
            ctx.arc(x, y, drawR + Math.max(4, Math.round(drawR * 0.4)), 0, Math.PI * 2)
            ctx.lineWidth = Math.max(2, Math.round(drawR * 0.25))
            ctx.strokeStyle = c
            ctx.stroke()
          } else if (p.id === this.store.visualizationCurrentId) {
            ctx.beginPath()
            ctx.arc(x, y, drawR + Math.max(4, Math.round(drawR * 0.4)), 0, Math.PI * 2)
            ctx.lineWidth = Math.max(2, Math.round(drawR * 0.25))
            ctx.strokeStyle = this.store.getColor('navix_accent_highlight')
            ctx.stroke()
          } else if (p.id >= 0 && p.id < this.store.visualizationClosedMask.length && this.store.visualizationClosedMask[p.id]) {
            const c = this.withAlpha(this.store.getColor('navix_node_explored'), this.store.theme === 'light' ? '77' : '99')
            ctx.beginPath()
            ctx.arc(x, y, drawR + Math.max(3, Math.round(drawR * 0.32)), 0, Math.PI * 2)
            ctx.lineWidth = Math.max(2, Math.round(drawR * 0.2))
            ctx.strokeStyle = c
            ctx.stroke()
          }
        }
        const nodeColor = p.color && p.color.length > 0 ? p.color : this.store.getDefaultGraphNodeColor()
        ctx.fillStyle = nodeColor
        ctx.beginPath()
        ctx.arc(x, y, drawR, 0, Math.PI * 2)
        ctx.fill()
        if (selected) {
          ctx.beginPath()
          ctx.arc(x, y, selectedR, 0, Math.PI * 2)
          ctx.lineWidth = Math.max(3, Math.round(drawR * 0.35))
          ctx.strokeStyle = this.store.getColor('navix_accent_highlight')
          ctx.stroke()
        }
        if (isStart || isEnd) {
          const markColor = isStart ? this.store.getColor('navix_node_start') : this.store.getColor('navix_node_end')
          ctx.beginPath()
          ctx.arc(x, y, drawR + Math.max(4, Math.round(drawR * 0.35)), 0, Math.PI * 2)
          ctx.lineWidth = Math.max(2, Math.round(drawR * 0.25))
          ctx.strokeStyle = markColor
          ctx.stroke()
          ctx.font = `${Math.max(12, Math.round(drawR * 1.2))}px sans-serif`
          ctx.fillStyle = markColor
          ctx.textAlign = 'center'
          ctx.textBaseline = 'middle'
          ctx.fillText(isStart ? 'S' : 'E', x, y)
          ctx.textAlign = 'start'
          ctx.textBaseline = 'alphabetic'
        }
        const fontSize = Math.max(10, Math.round(drawR * 1.6))
        const lx = x + drawR + 6
        const ly = y - drawR - 6
        const ty = ly < fontSize ? y + drawR + fontSize : ly
        ctx.font = `${fontSize}px sans-serif`
        ctx.fillStyle = this.store.getColor('navix_text_primary')
        ctx.fillText(`${p.id}`, lx, ty)
        if (selected && this.store.graphSelectedShowLabel) {
          const nodeLabel = p.label && p.label.length > 0 ? p.label : '无标签'
          ctx.font = `${Math.max(10, Math.round(fontSize * 0.9))}px sans-serif`
          ctx.fillText(nodeLabel, lx, ty + Math.max(12, Math.round(fontSize * 0.95)))
        }
      }
    }

    if (this.graphLinking && this.graphLinkHoverNodeId > 0) {
      const n = this.store.getGraphNodeById(this.graphLinkHoverNodeId)
      if (n) {
        const x = n.position.col * cell
        const y = n.position.row * cell
        const label = n.label && n.label.length > 0 ? n.label : '无标签'
        ctx.font = `12px sans-serif`
        ctx.fillStyle = this.store.getColor('navix_text_primary')
        ctx.fillText(label, x + 10, y + 16)
      }
    }
  }

  @Builder
  GraphCanvas() {
    if (this.shouldShowGraphCanvas()) {
      Stack() {
        Canvas(this.graphContext)
          .width(this.getGraphCanvasWidth())
          .height(this.getGraphCanvasHeight())
          .position({ x: 0, y: 0 })
          .hitTestBehavior(HitTestMode.Transparent)
          .onReady(() => {
            this.graphCanvasReady = true
            this.graphDrawSignature = ''
            this.drawGraphCanvas()
          })

        ForEach([this.buildGraphDrawSignature()], (_sig: string) => {
          Text('')
            .width(0)
            .height(0)
            .opacity(0)
            .onAppear(() => {
              this.drawGraphCanvas()
            })
        }, (sig: string) => sig)
      }
      .width(this.getGraphCanvasWidth())
      .height(this.getGraphCanvasHeight())
      .alignContent(Alignment.TopStart)
    }
  }

  @Builder
  GraphEditMenuAnchor() {
    if (this.store.currentMapType === MapType.GRAPH && this.store.currentTool === ToolType.GRAPH_EDIT) {
      if (this.store.getSelectedGraphNode() !== null) {
        Column()
          .width(1)
          .height(1)
          .position({
            x: this.store.getSelectedGraphNode()!.position.col * this.getScaledCellSize(),
            y: this.store.getSelectedGraphNode()!.position.row * this.getScaledCellSize()
          })
          .bindMenu(this.store.graphEditMenuOpen, [
            {
              value: '编辑标签',
              action: () => {
                this.store.closeGraphEditMenu()
                this.store.openGraphEditDialog()
              }
            },
            {
              value: '编辑颜色',
              action: () => {
                this.store.closeGraphEditMenu()
                this.store.openGraphEditDialog()
              }
            },
            {
              value: '编辑大小',
              action: () => {
                this.store.closeGraphEditMenu()
                this.store.openGraphEditDialog()
              }
            }
          ], {
            onDisappear: () => {
              this.store.closeGraphEditMenu()
            }
          })
      }
    }
  }

  shouldShowVisualization(): boolean {
    return this.algorithm === null && this.store.visualizationMode !== VisualizationMode.NONE
  }

  shouldShowVisualizationPath(): boolean {
    if (!this.shouldShowVisualization()) {
      return false
    }
    if (!this.store.visualizationFound) {
      return false
    }
    if (this.store.visualizationMode !== VisualizationMode.TIMELINE) {
      return false
    }
    if (this.store.searchSteps.length === 0) {
      return false
    }
    return this.store.currentStep >= this.store.searchSteps.length - 1
  }

  getVisualizationOverlayColor(row: number, col: number, base: NodeType): ResourceColor | null {
    if (!this.shouldShowVisualization()) {
      return null
    }
    if (base === NodeType.START || base === NodeType.END || base === NodeType.OBSTACLE) {
      return null
    }
    const id = row * this.store.mapData.cols + col
    if (id < 0 || id >= this.store.mapData.rows * this.store.mapData.cols) {
      return null
    }
    if (this.shouldShowVisualizationPath() && id < this.store.visualizationPathMask.length && this.store.visualizationPathMask[id]) {
      return this.store.getColor('navix_node_path')
    }
    if (id === this.store.visualizationCurrentId) {
      return this.store.getColor('navix_accent_highlight')
    }
    if (id < this.store.visualizationClosedMask.length && this.store.visualizationClosedMask[id]) {
      return this.store.getColor('navix_node_explored')
    }
    return null
  }

  getVisualizationOverlayOpacity(row: number, col: number, base: NodeType): number {
    const color = this.getVisualizationOverlayColor(row, col, base)
    if (color === null) {
      return 0
    }
    const id = row * this.store.mapData.cols + col
    if (this.shouldShowVisualizationPath() && id < this.store.visualizationPathMask.length && this.store.visualizationPathMask[id]) {
      return 0.6
    }
    if (id === this.store.visualizationCurrentId) {
      return 0.55
    }
    return 0.35
  }

  @Builder
  VisualizationOverlay(row: number, col: number, base: NodeType) {
    if (this.shouldShowVisualization()) {
      if (this.getVisualizationOverlayColor(row, col, base) !== null) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.getVisualizationOverlayColor(row, col, base)!)
          .opacity(this.getVisualizationOverlayOpacity(row, col, base))
      }
    }
  }

  shouldShowLegend(): boolean {
    return this.algorithm === null
      && this.store.selectedAlgorithms.length > 0
      && this.store.visualizationMode === VisualizationMode.NONE
  }

  formatElapsed(ms: number): string {
    if (!Number.isFinite(ms) || ms < 0) {
      return '0ms'
    }
    if (ms >= 1000) {
      return `${(ms / 1000).toFixed(2)}s`
    }
    return `${Math.round(ms)}ms`
  }

  getLegendOverallStatus(): string {
    if (this.store.currentMapType === MapType.GRID) {
      if (!this.store.startPos || !this.store.endPos) {
        return '未设置起点/终点'
      }
    } else if (this.store.currentMapType === MapType.GRAPH) {
      if (this.store.graphStartNodeId <= 0 || this.store.graphEndNodeId <= 0) {
        return '未设置起点/终点'
      }
    } else {
      return '未设置起点/终点'
    }
    if (this.store.compareResults.length === 0) {
      return '未运行'
    }
    for (let i = 0; i < this.store.compareResults.length; i++) {
      if (this.store.compareResults[i].implemented) {
        return '已运行'
      }
    }
    return '未实现'
  }

  getLegendPathText(algo: AlgorithmSpec): string {
    if (this.store.currentMapType === MapType.GRID) {
      if (!this.store.startPos || !this.store.endPos) {
        return '-'
      }
    } else if (this.store.currentMapType === MapType.GRAPH) {
      if (this.store.graphStartNodeId <= 0 || this.store.graphEndNodeId <= 0) {
        return '-'
      }
    } else {
      return '-'
    }
    const result = this.store.getCompareResult(algo.id)
    if (!result) {
      return '-'
    }
    if (!result.implemented) {
      return '未实现'
    }
    if (!result.found) {
      return '无'
    }
    if (this.store.currentMapType === MapType.GRAPH) {
      if (!Number.isFinite(result.cost)) {
        return '-'
      }
      const c = result.cost
      if (Math.abs(c - Math.round(c)) < 1e-6) {
        return `${Math.round(c)}`
      }
      return `${c.toFixed(2)}`
    }
    return `${result.pathLength}`
  }

  getLegendExploredText(algo: AlgorithmSpec): string {
    if (this.store.currentMapType === MapType.GRID) {
      if (!this.store.startPos || !this.store.endPos) {
        return '-'
      }
    } else if (this.store.currentMapType === MapType.GRAPH) {
      if (this.store.graphStartNodeId <= 0 || this.store.graphEndNodeId <= 0) {
        return '-'
      }
    } else {
      return '-'
    }
    const result = this.store.getCompareResult(algo.id)
    if (!result || !result.implemented) {
      return '-'
    }
    return `${result.exploredCount}`
  }

  getLegendTimeText(algo: AlgorithmSpec): string {
    if (this.store.currentMapType === MapType.GRID) {
      if (!this.store.startPos || !this.store.endPos) {
        return '-'
      }
    } else if (this.store.currentMapType === MapType.GRAPH) {
      if (this.store.graphStartNodeId <= 0 || this.store.graphEndNodeId <= 0) {
        return '-'
      }
    } else {
      return '-'
    }
    const result = this.store.getCompareResult(algo.id)
    if (!result || !result.implemented) {
      return '-'
    }
    return this.formatElapsed(result.elapsedMs)
  }

  @Builder
  LegendOverlay() {
    if (this.shouldShowLegend()) {
      Column({ space: 8 }) {
        Row() {
          Text('路径图例')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.store.getColor('navix_text_primary'))

          Blank()

          Text(this.getLegendOverallStatus())
            .fontSize(10)
            .fontColor(this.store.getColor('navix_text_secondary'))
        }
        .width('100%')

        Row() {
          Text('算法')
            .fontSize(10)
            .fontColor(this.store.getColor('navix_text_secondary'))
            .layoutWeight(1)

          Text(this.store.currentMapType === MapType.GRAPH ? '代价' : '路径')
            .fontSize(10)
            .fontColor(this.store.getColor('navix_text_secondary'))
            .width(42)
            .textAlign(TextAlign.Center)

          Text('探索')
            .fontSize(10)
            .fontColor(this.store.getColor('navix_text_secondary'))
            .width(52)
            .textAlign(TextAlign.Center)

          Text('时间')
            .fontSize(10)
            .fontColor(this.store.getColor('navix_text_secondary'))
            .width(56)
            .textAlign(TextAlign.Center)
        }
        .width('100%')

        Divider()
          .color(this.store.getColor('navix_border_color'))

        ForEach(this.store.selectedAlgorithms, (algo: AlgorithmSpec) => {
          Column({ space: 6 }) {
            Row({ space: 8 }) {
              Row({ space: 6 }) {
                Column()
                  .width(10)
                  .height(10)
                  .borderRadius(2)
                  .backgroundColor(this.store.getAlgorithmPathColor(algo))

                Text(this.store.getAlgorithmLabel(algo))
                  .fontSize(11)
                  .fontColor(this.store.getColor('navix_text_primary'))
              }
              .layoutWeight(1)

              Text(this.getLegendPathText(algo))
                .fontSize(11)
                .fontColor(this.store.getColor('navix_text_primary'))
                .width(42)
                .textAlign(TextAlign.Center)

              Text(this.getLegendExploredText(algo))
                .fontSize(11)
                .fontColor(this.store.getColor('navix_text_primary'))
                .width(52)
                .textAlign(TextAlign.Center)

              Text(this.getLegendTimeText(algo))
                .fontSize(11)
                .fontColor(this.store.getColor('navix_text_primary'))
                .width(56)
                .textAlign(TextAlign.Center)
            }
            .width('100%')

            Divider()
              .color(this.store.getColor('navix_border_color'))
          }
          .width('100%')
        }, (algo: AlgorithmSpec) => `${algo.id}`)
      }
      .alignItems(HorizontalAlign.Start)
      .width(260)
      .padding(10)
      .borderRadius(6)
      .border({ width: 1, color: this.store.getColor('navix_border_color') })
      .backgroundColor(this.store.getColor('navix_bg_canvas'))
      .shadow({ radius: 12, color: '#33000000', offsetX: 0, offsetY: 4 })
      .clip(true)
      .position({ x: MINIMAP_MARGIN, y: MINIMAP_MARGIN })
    }
  }

  applyAtPoint(x: number, y: number): void {
    const size = this.getScaledCellSize()
    if (size <= 0) {
      return
    }
    const offsetX = this.horizontalScroller.currentOffset().xOffset
    const offsetY = this.verticalScroller.currentOffset().yOffset
    const col = Math.floor((x + offsetX) / size)
    const row = Math.floor((y + offsetY) / size)
    const key = `${row}-${col}`
    if (key === this.lastPaintKey) {
      return
    }
    this.lastPaintKey = key
    this.store.applyToolAt(row, col)
  }

  applyGraphAtPoint(x: number, y: number): void {
    const size = this.getScaledCellSize()
    if (size <= 0) {
      return
    }
    const offsetX = this.horizontalScroller.currentOffset().xOffset
    const offsetY = this.verticalScroller.currentOffset().yOffset
    const px = x + offsetX
    const py = y + offsetY
    const col = Math.round(px / size)
    const row = Math.round(py / size)
    if (row < 0 || col < 0) {
      return
    }
    const dx = px - col * size
    const dy = py - row * size
    const threshold = Math.max(6, Math.round(size * 0.25))
    if (dx * dx + dy * dy > threshold * threshold) {
      return
    }
    const key = `${row}-${col}`
    if (key === this.lastPaintKey) {
      return
    }
    this.lastPaintKey = key
    this.store.applyGraphToolAt(row, col)
  }

  pickGraphVertexAtPoint(x: number, y: number): GridPos | null {
    const size = this.getScaledCellSize()
    if (size <= 0) {
      return null
    }
    const offsetX = this.horizontalScroller.currentOffset().xOffset
    const offsetY = this.verticalScroller.currentOffset().yOffset
    const px = x + offsetX
    const py = y + offsetY
    const col = Math.round(px / size)
    const row = Math.round(py / size)
    if (row < 0 || col < 0) {
      return null
    }
    const dx = px - col * size
    const dy = py - row * size
    const threshold = Math.max(6, Math.round(size * 0.25))
    if (dx * dx + dy * dy > threshold * threshold) {
      return null
    }
    return { row: row, col: col }
  }

  pickGraphVertexAtPointLoose(x: number, y: number): GridPos | null {
    const size = this.getScaledCellSize()
    if (size <= 0) {
      return null
    }
    const offsetX = this.horizontalScroller.currentOffset().xOffset
    const offsetY = this.verticalScroller.currentOffset().yOffset
    const px = x + offsetX
    const py = y + offsetY
    const col = Math.round(px / size)
    const row = Math.round(py / size)
    if (row < 0 || col < 0) {
      return null
    }
    return { row: row, col: col }
  }

  private pickGraphEdgeAtPoint(x: number, y: number): number {
    if (this.store.currentMapType !== MapType.GRAPH) {
      return -1
    }
    if (this.store.graphEdges.length === 0) {
      return -1
    }
    const size = this.getScaledCellSize()
    if (size <= 0) {
      return -1
    }
    const offsetX = this.horizontalScroller.currentOffset().xOffset
    const offsetY = this.verticalScroller.currentOffset().yOffset
    const px = x + offsetX
    const py = y + offsetY
    const threshold = Math.max(8, Math.round(size * 0.22))
    const thresh2 = threshold * threshold
    let bestId = -1
    let bestD2 = thresh2 + 1
    for (let i = 0; i < this.store.graphEdges.length; i++) {
      const e = this.store.graphEdges[i]
      const s = this.store.getGraphNodeById(e.sourceId)
      const t = this.store.getGraphNodeById(e.targetId)
      if (!s || !t) {
        continue
      }
      const pts = this.computeGraphEdgeEndpoints(s, t, size)
      const dx = pts.x2 - pts.x1
      const dy = pts.y2 - pts.y1
      const len2 = dx * dx + dy * dy
      let tt = 0
      if (len2 > 1e-6) {
        tt = ((px - pts.x1) * dx + (py - pts.y1) * dy) / len2
        if (tt < 0) {
          tt = 0
        } else if (tt > 1) {
          tt = 1
        }
      }
      const cx = pts.x1 + dx * tt
      const cy = pts.y1 + dy * tt
      const ddx = px - cx
      const ddy = py - cy
      const d2 = ddx * ddx + ddy * ddy
      if (d2 <= thresh2 && d2 < bestD2) {
        bestD2 = d2
        bestId = e.id
      }
    }
    return bestId
  }

  private startGraphLinking(sourceId: number, x: number, y: number): void {
    const offsetX = this.horizontalScroller.currentOffset().xOffset
    const offsetY = this.verticalScroller.currentOffset().yOffset
    this.graphLinking = true
    this.graphLinkSourceId = sourceId
    this.graphLinkPreviewX = x + offsetX
    this.graphLinkPreviewY = y + offsetY
    this.graphLinkHoverNodeId = -1
  }

  private updateGraphLinkPreview(x: number, y: number): void {
    const offsetX = this.horizontalScroller.currentOffset().xOffset
    const offsetY = this.verticalScroller.currentOffset().yOffset
    this.graphLinkPreviewX = x + offsetX
    this.graphLinkPreviewY = y + offsetY
    const v = this.pickGraphVertexAtPoint(x, y)
    if (!v) {
      this.graphLinkHoverNodeId = -1
      return
    }
    const node = this.store.getGraphNodeAt(v.row, v.col)
    this.graphLinkHoverNodeId = node ? node.id : -1
  }

  private stopGraphLinking(): void {
    this.graphLinking = false
    this.graphLinkSourceId = -1
    this.graphLinkHoverNodeId = -1
  }

  private withAlpha(color: string, alphaHex: string): string {
    const hex = color.startsWith('#') ? color.slice(1) : color
    if (hex.length === 6) {
      return `#${alphaHex}${hex}`
    }
    return color
  }

  private getGraphPanTrackColor(): string {
    const base = this.store.getColor('navix_border_color')
    return this.withAlpha(base, this.store.theme === 'light' ? '55' : '66')
  }

  private getGraphPanThumbColor(): string {
    const base = this.store.getColor('navix_text_secondary')
    return this.withAlpha(base, this.store.theme === 'light' ? '88' : 'AA')
  }

  private getGraphPanBarSize(): number {
    return 16
  }

  private getGraphPanThumbLong(): number {
    return 64
  }

  private getGraphPanMaxSteps(): number {
    return 60
  }

  private getGraphPanVTrackLen(): number {
    return Math.max(1, this.canvasHeight - this.getGraphPanBarSize())
  }

  private getGraphPanHTrackLen(): number {
    return Math.max(1, this.canvasWidth - this.getGraphPanBarSize())
  }

  private getGraphPanVRange(): number {
    return Math.max(1, this.getGraphPanVTrackLen() - this.getGraphPanThumbLong())
  }

  private getGraphPanHRange(): number {
    return Math.max(1, this.getGraphPanHTrackLen() - this.getGraphPanThumbLong())
  }

  private getGraphPanVPos(): number {
    const max = this.getGraphPanMaxSteps()
    return Math.round((this.graphPanVValue + max) / (max * 2) * this.getGraphPanVRange())
  }

  private getGraphPanHPos(): number {
    const max = this.getGraphPanMaxSteps()
    return Math.round((this.graphPanHValue + max) / (max * 2) * this.getGraphPanHRange())
  }

  private cancelGraphPanResetH(): void {
    if (this.graphPanResetHId >= 0) {
      clearTimeout(this.graphPanResetHId)
      this.graphPanResetHId = -1
    }
  }

  private cancelGraphPanResetV(): void {
    if (this.graphPanResetVId >= 0) {
      clearTimeout(this.graphPanResetVId)
      this.graphPanResetVId = -1
    }
  }

  private tickGraphPanResetH(startVal: number, startMs: number, durationMs: number): void {
    const t = (Date.now() - startMs) / durationMs
    if (t >= 1) {
      this.graphPanHValue = 0
      this.graphPanResetHId = -1
      return
    }
    const eased = 1 - Math.pow(1 - t, 3)
    const next = Math.round(startVal * (1 - eased))
    this.graphPanHValue = next
    if (next === 0) {
      this.graphPanResetHId = -1
      return
    }
    this.graphPanResetHId = setTimeout(() => {
      this.tickGraphPanResetH(startVal, startMs, durationMs)
    }, 16)
  }

  private tickGraphPanResetV(startVal: number, startMs: number, durationMs: number): void {
    const t = (Date.now() - startMs) / durationMs
    if (t >= 1) {
      this.graphPanVValue = 0
      this.graphPanResetVId = -1
      return
    }
    const eased = 1 - Math.pow(1 - t, 3)
    const next = Math.round(startVal * (1 - eased))
    this.graphPanVValue = next
    if (next === 0) {
      this.graphPanResetVId = -1
      return
    }
    this.graphPanResetVId = setTimeout(() => {
      this.tickGraphPanResetV(startVal, startMs, durationMs)
    }, 16)
  }

  private startGraphPanResetH(): void {
    this.cancelGraphPanResetH()
    const startVal = this.graphPanHValue
    if (startVal === 0) {
      return
    }
    this.tickGraphPanResetH(startVal, Date.now(), 320)
  }

  private startGraphPanResetV(): void {
    this.cancelGraphPanResetV()
    const startVal = this.graphPanVValue
    if (startVal === 0) {
      return
    }
    this.tickGraphPanResetV(startVal, Date.now(), 320)
  }

  @Builder
  GraphPanBars() {
    if (this.store.currentMapType === MapType.GRAPH) {
      Stack() {
        Column()
          .width(this.getGraphPanBarSize())
          .height(this.getGraphPanVTrackLen())
          .backgroundColor(this.getGraphPanTrackColor())
          .borderRadius(Math.round(this.getGraphPanBarSize() / 2))
          .border({ width: 1, color: this.getGraphPanTrackColor() })

        Column()
          .width(this.getGraphPanBarSize())
          .height(this.getGraphPanThumbLong())
          .backgroundColor(this.getGraphPanThumbColor())
          .borderRadius(Math.round(this.getGraphPanBarSize() / 2))
          .position({ x: 0, y: this.getGraphPanVPos() })
          .gesture(
            PanGesture({ direction: PanDirection.Vertical, distance: 1 })
              .onActionStart((_event?: GestureEvent) => {
                this.cancelGraphPanResetV()
                this.graphPanVStartPos = this.getGraphPanVPos()
              })
              .onActionUpdate((event?: GestureEvent) => {
                if (!event) {
                  return
                }
                const rangeV = this.getGraphPanVRange()
                const maxSteps = this.getGraphPanMaxSteps()
                const nextPos = Math.max(0, Math.min(rangeV, this.graphPanVStartPos + event.offsetY))
                const nextVal = Math.round(nextPos / rangeV * (maxSteps * 2) - maxSteps)
                const delta = nextVal - this.graphPanVValue
                if (delta !== 0) {
                  this.graphPanVValue = nextVal
                  this.store.shiftGraphNodes(-delta, 0)
                }
              })
              .onActionEnd((_event?: GestureEvent) => {
                this.startGraphPanResetV()
              })
          )
      }
      .width(this.getGraphPanBarSize())
      .height(this.getGraphPanVTrackLen())
      .position({ right: 0 })

      Stack() {
        Row()
          .width(this.getGraphPanHTrackLen())
          .height(this.getGraphPanBarSize())
          .backgroundColor(this.getGraphPanTrackColor())
          .borderRadius(Math.round(this.getGraphPanBarSize() / 2))
          .border({ width: 1, color: this.getGraphPanTrackColor() })

        Row()
          .width(this.getGraphPanThumbLong())
          .height(this.getGraphPanBarSize())
          .backgroundColor(this.getGraphPanThumbColor())
          .borderRadius(Math.round(this.getGraphPanBarSize() / 2))
          .position({ x: this.getGraphPanHPos(), y: 0 })
          .gesture(
            PanGesture({ direction: PanDirection.Horizontal, distance: 1 })
              .onActionStart((_event?: GestureEvent) => {
                this.cancelGraphPanResetH()
                this.graphPanHStartPos = this.getGraphPanHPos()
              })
              .onActionUpdate((event?: GestureEvent) => {
                if (!event) {
                  return
                }
                const rangeH = this.getGraphPanHRange()
                const maxSteps = this.getGraphPanMaxSteps()
                const nextPos = Math.max(0, Math.min(rangeH, this.graphPanHStartPos + event.offsetX))
                const nextVal = Math.round(nextPos / rangeH * (maxSteps * 2) - maxSteps)
                const delta = nextVal - this.graphPanHValue
                if (delta !== 0) {
                  this.graphPanHValue = nextVal
                  this.store.shiftGraphNodes(0, -delta)
                }
              })
              .onActionEnd((_event?: GestureEvent) => {
                this.startGraphPanResetH()
              })
          )
      }
      .width(this.getGraphPanHTrackLen())
      .height(this.getGraphPanBarSize())
      .position({ bottom: 0 })
    }
  }

  getMinimapColor(type: NodeType): string {
    if (this.store.theme === 'light') {
      switch (type) {
        case NodeType.EMPTY:
          return this.store.params.backgroundColor || '#FFFFFF'
        case NodeType.START:
          return '#4CAF50'
        case NodeType.END:
          return '#F44336'
        case NodeType.OBSTACLE:
          return '#424242'
        case NodeType.PATH:
          return '#FFD600'
        case NodeType.EXPLORED:
          return '#90CAF9'
        default:
          return '#FFFFFF'
      }
    }
    switch (type) {
      case NodeType.EMPTY:
        return this.store.params.backgroundColor || '#1A1A1A'
      case NodeType.START:
        return '#66BB6A'
      case NodeType.END:
        return '#EF5350'
      case NodeType.OBSTACLE:
        return '#757575'
      case NodeType.PATH:
        return '#FFEE58'
      case NodeType.EXPLORED:
        return '#42A5F5'
      default:
        return '#1A1A1A'
    }
  }

  private getMinimapViewportSize(): MinimapViewportSize {
    const bar = this.store.currentMapType === MapType.GRAPH ? this.getGraphPanBarSize() : SCROLL_BAR_SIZE
    const vw = this.canvasWidth > 0 ? Math.max(1, this.canvasWidth - bar) : 1
    const vh = this.canvasHeight > 0 ? Math.max(1, this.canvasHeight - bar) : 1
    const res: MinimapViewportSize = { vw: vw, vh: vh }
    return res
  }

  private getGraphMinimapBounds(): GraphMinimapBounds {
    if (this.store.graphNodes.length === 0) {
      const res: GraphMinimapBounds = { minRow: 0, minCol: 0, maxRow: this.store.graphVisualRows, maxCol: this.store.graphVisualCols }
      return res
    }
    let minRow = this.store.graphNodes[0].position.row
    let maxRow = minRow
    let minCol = this.store.graphNodes[0].position.col
    let maxCol = minCol
    for (let i = 1; i < this.store.graphNodes.length; i++) {
      const p = this.store.graphNodes[i].position
      if (p.row < minRow) {
        minRow = p.row
      }
      if (p.row > maxRow) {
        maxRow = p.row
      }
      if (p.col < minCol) {
        minCol = p.col
      }
      if (p.col > maxCol) {
        maxCol = p.col
      }
    }
    const pad = 2
    minRow = minRow - pad
    minCol = minCol - pad
    maxRow = maxRow + pad
    maxCol = maxCol + pad

    const size = this.getScaledCellSize()
    const vp = this.getMinimapViewportSize()
    const reqRows = Math.max(1, Math.ceil(vp.vh / Math.max(1, size)))
    const reqCols = Math.max(1, Math.ceil(vp.vw / Math.max(1, size)))
    const curRows = Math.max(1, maxRow - minRow + 1)
    const curCols = Math.max(1, maxCol - minCol + 1)
    if (curRows < reqRows) {
      maxRow = maxRow + (reqRows - curRows)
    }
    if (curCols < reqCols) {
      maxCol = maxCol + (reqCols - curCols)
    }

    const res: GraphMinimapBounds = { minRow: minRow, minCol: minCol, maxRow: maxRow, maxCol: maxCol }
    return res
  }

  getMinimapViewRect(): MinimapViewRect {
    const size = this.getScaledCellSize()
    const vp = this.getMinimapViewportSize()
    let contentW = 1
    let contentH = 1
    let originX = 0
    let originY = 0
    if (this.store.currentMapType === MapType.GRAPH) {
      const b = this.getGraphMinimapBounds()
      const padPx = 10
      originX = b.minCol * size - padPx / 2
      originY = b.minRow * size - padPx / 2
      contentW = Math.max(1, (b.maxCol - b.minCol + 1) * size + padPx)
      contentH = Math.max(1, (b.maxRow - b.minRow + 1) * size + padPx)
    } else {
      contentW = Math.max(1, this.store.mapData.cols * size + 10)
      contentH = Math.max(1, this.store.mapData.rows * size + 10)
    }

    const w = Math.max(2, Math.min(MINIMAP_SIZE, Math.round(vp.vw / contentW * MINIMAP_SIZE)))
    const h = Math.max(2, Math.min(MINIMAP_SIZE, Math.round(vp.vh / contentH * MINIMAP_SIZE)))

    const centerX = (this.store.currentMapType === MapType.GRAPH ? 0 : this.scrollX) + vp.vw / 2
    const centerY = (this.store.currentMapType === MapType.GRAPH ? 0 : this.scrollY) + vp.vh / 2
    const cx = Math.round(((centerX - originX) / contentW) * MINIMAP_SIZE)
    const cy = Math.round(((centerY - originY) / contentH) * MINIMAP_SIZE)

    const x = Math.max(0, Math.min(MINIMAP_SIZE - w, cx - Math.round(w / 2)))
    const y = Math.max(0, Math.min(MINIMAP_SIZE - h, cy - Math.round(h / 2)))
    return { x: x, y: y, w: w, h: h }
  }

  getMinimapCellColorAt(r: number, c: number): string {
    if (this.store.currentMapType === MapType.GRAPH) {
      const b = this.getGraphMinimapBounds()
      const spanR = Math.max(1, b.maxRow - b.minRow + 1)
      const spanC = Math.max(1, b.maxCol - b.minCol + 1)
      const rr = b.minRow + Math.floor(r / MINIMAP_CELLS * spanR)
      const cc = b.minCol + Math.floor(c / MINIMAP_CELLS * spanC)
      if (this.store.hasGraphNode(rr, cc)) {
        return this.store.getColor('navix_accent_highlight')
      }
      return this.getMinimapColor(NodeType.EMPTY)
    }
    const rr = Math.min(this.store.mapData.rows - 1, Math.floor(r / MINIMAP_CELLS * this.store.mapData.rows))
    const cc = Math.min(this.store.mapData.cols - 1, Math.floor(c / MINIMAP_CELLS * this.store.mapData.cols))
    return this.getMinimapColor(this.store.mapData.grid[rr][cc])
  }

  jumpToMinimapPoint(x: number, y: number): void {
    const size = this.getScaledCellSize()
    const vp = this.getMinimapViewportSize()
    let contentW = 1
    let contentH = 1
    let originX = 0
    let originY = 0
    if (this.store.currentMapType === MapType.GRAPH) {
      const b = this.getGraphMinimapBounds()
      const padPx = 10
      originX = b.minCol * size - padPx / 2
      originY = b.minRow * size - padPx / 2
      contentW = Math.max(1, (b.maxCol - b.minCol + 1) * size + padPx)
      contentH = Math.max(1, (b.maxRow - b.minRow + 1) * size + padPx)
    } else {
      contentW = Math.max(1, this.store.mapData.cols * size + 10)
      contentH = Math.max(1, this.store.mapData.rows * size + 10)
    }

    const desiredCenterX = originX + (x / MINIMAP_SIZE) * contentW
    const desiredCenterY = originY + (y / MINIMAP_SIZE) * contentH

    if (this.store.currentMapType === MapType.GRAPH) {
      const currentCenterX = vp.vw / 2
      const currentCenterY = vp.vh / 2
      const deltaCol = Math.round((desiredCenterX - currentCenterX) / size)
      const deltaRow = Math.round((desiredCenterY - currentCenterY) / size)
      if (deltaRow !== 0 || deltaCol !== 0) {
        this.store.shiftGraphNodes(-deltaRow, -deltaCol)
      }
      return
    }

    const maxX = Math.max(0, contentW - vp.vw)
    const maxY = Math.max(0, contentH - vp.vh)
    const targetX = Math.max(0, Math.min(maxX, desiredCenterX - vp.vw / 2))
    const targetY = Math.max(0, Math.min(maxY, desiredCenterY - vp.vh / 2))

    this.horizontalScroller.scrollTo({ xOffset: targetX, yOffset: 0, animation: false })
    this.verticalScroller.scrollTo({ xOffset: 0, yOffset: targetY, animation: false })
    this.scrollX = targetX
    this.scrollY = targetY
  }

  clampMinimapPosition(): void {
    const maxX = Math.max(0, this.canvasWidth - MINIMAP_SIZE - MINIMAP_MARGIN)
    const maxY = Math.max(0, this.canvasHeight - MINIMAP_SIZE - MINIMAP_MARGIN)
    const minX = this.canvasWidth > MINIMAP_SIZE + MINIMAP_MARGIN ? MINIMAP_MARGIN : 0
    const minY = this.canvasHeight > MINIMAP_SIZE + MINIMAP_MARGIN ? MINIMAP_MARGIN : 0
    this.minimapX = Math.max(minX, Math.min(maxX, this.minimapX))
    this.minimapY = Math.max(minY, Math.min(maxY, this.minimapY))
  }

  ensureMinimapPositionInitialized(): void {
    if (this.minimapInitialized) {
      this.clampMinimapPosition()
      return
    }
    if (this.canvasWidth <= 0 || this.canvasHeight <= 0) {
      return
    }
    this.minimapX = Math.max(0, this.canvasWidth - MINIMAP_SIZE - MINIMAP_MARGIN)
    this.minimapY = Math.max(0, MINIMAP_MARGIN)
    this.minimapInitialized = true
    this.clampMinimapPosition()
  }

  getCellColor(type: NodeType): ResourceColor {
    if (this.store.theme === 'light') {
      switch (type) {
        case NodeType.EMPTY:
          return this.store.params.backgroundColor || '#FFFFFF'
        case NodeType.START:
          return '#4CAF50'
        case NodeType.END:
          return '#F44336'
        case NodeType.OBSTACLE:
          return '#424242'
        case NodeType.PATH:
          return '#FFD600'
        case NodeType.EXPLORED:
          return '#90CAF9'
        default:
          return '#FFFFFF'
      }
    } else {
      switch (type) {
        case NodeType.EMPTY:
          return this.store.params.backgroundColor || '#1A1A1A'
        case NodeType.START:
          return '#66BB6A'
        case NodeType.END:
          return '#EF5350'
        case NodeType.OBSTACLE:
          return '#757575'
        case NodeType.PATH:
          return '#FFEE58'
        case NodeType.EXPLORED:
          return '#42A5F5'
        default:
          return '#1A1A1A'
      }
    }
  }

  build() {
    Column() {
      Stack() {
        Scroll(this.horizontalScroller) {
          Scroll(this.verticalScroller) {
            Stack() {
              if (this.store.currentMapType === MapType.GRID) {
                Column({ space: 0 }) {
                  ForEach(this.store.mapData.grid, (row: NodeType[], rowIndex: number) => {
                    Row({ space: 0 }) {
                      ForEach(row, (cell: NodeType, colIndex: number) => {
                        if (this.algorithm === null && this.store.currentTool === ToolType.SELECT) {
                          if (this.isCellSelected(rowIndex, colIndex)) {
                            Stack() {
                              Column()
                                .width('100%')
                                .height('100%')
                                .backgroundColor(this.getCellColor(this.getDisplayNodeType(rowIndex, colIndex, cell)))
                              this.VisualizationOverlay(rowIndex, colIndex, cell)
                              Column()
                                .width('100%')
                                .height('100%')
                                .border({ width: 2, color: this.store.getColor('navix_accent_highlight') })
                                .backgroundColor(Color.Transparent)
                            }
                              .width(this.getScaledCellSize())
                              .height(this.getScaledCellSize())
                              .border({
                                width: this.store.params.showGridLines ? 1 : 0,
                                color: this.store.params.gridLineColor || this.store.getColor('navix_grid_line')
                              })
                              .onClick(() => {
                                this.store.selectCell(rowIndex, colIndex)
                                this.store.openSelectedCellMenu()
                              })
                              .bindMenu(this.store.selectedCellMenuOpen && this.isCellSelected(rowIndex, colIndex), [
                                {
                                  value: '设为障碍',
                                  action: () => {
                                    this.store.setCellAsObstacle(rowIndex, colIndex)
                                  }
                                },
                                {
                                  value: '设为起点',
                                  action: () => {
                                    this.store.setCellAsStart(rowIndex, colIndex)
                                  }
                                },
                                {
                                  value: '设为终点',
                                  action: () => {
                                    this.store.setCellAsEnd(rowIndex, colIndex)
                                  }
                                }
                              ], {
                                onDisappear: () => {
                                  this.store.closeSelectedCellMenu()
                                }
                              })
                          } else {
                            Stack() {
                              Column()
                                .width('100%')
                                .height('100%')
                                .backgroundColor(this.getCellColor(this.getDisplayNodeType(rowIndex, colIndex, cell)))
                              this.VisualizationOverlay(rowIndex, colIndex, cell)
                            }
                              .width(this.getScaledCellSize())
                              .height(this.getScaledCellSize())
                              .border({
                                width: this.store.params.showGridLines ? 1 : 0,
                                color: this.store.params.gridLineColor || this.store.getColor('navix_grid_line')
                              })
                              .onClick(() => {
                                this.store.selectCell(rowIndex, colIndex)
                              })
                          }
                        } else {
                          Stack() {
                            Column()
                              .width('100%')
                              .height('100%')
                              .backgroundColor(this.getCellColor(this.getDisplayNodeType(rowIndex, colIndex, cell)))
                            this.VisualizationOverlay(rowIndex, colIndex, cell)
                          }
                            .width(this.getScaledCellSize())
                            .height(this.getScaledCellSize())
                            .border({
                              width: this.store.params.showGridLines ? 1 : 0,
                              color: this.store.params.gridLineColor || this.store.getColor('navix_grid_line')
                            })
                            .onClick(() => {
                              if (this.algorithm !== null) {
                                return
                              }
                              if (this.store.currentTool === ToolType.RANDOM_OBSTACLE) {
                                return
                              }
                              this.store.applyToolAt(rowIndex, colIndex)
                            })
                        }
                      }, (_cell: NodeType, colIndex: number) => `${this.store.mapVersion}-${rowIndex}-${colIndex}`)
                    }
                  }, (_row: NodeType[], rowIndex: number) => `${this.store.mapVersion}-${rowIndex}`)
                }

                this.ComparePathPolylineOverlay()
              } else if (this.store.currentMapType === MapType.GRAPH) {
                this.GraphCanvas()
                this.GraphEditMenuAnchor()
              } else {
                Column()
                  .width(this.store.mapData.cols * this.getScaledCellSize())
                  .height(this.store.mapData.rows * this.getScaledCellSize())
                  .backgroundColor(this.store.getColor('navix_bg_canvas'))
              }
            }
            .alignContent(Alignment.TopStart)
            .margin({ right: 10, bottom: 10 })
            .onTouch((event: TouchEvent) => {
              if (event.type === TouchType.Down) {
                try {
                  this.getUIContext().getFocusController().requestFocus('navixRoot')
                } catch (_err) {
                }
              }
              const t = event.touches?.[0]
              if (!t) {
                return
              }
              const editGrid = this.canEditGrid()
              const editGraph = !editGrid && this.canEditGraph()
              const graphSelect = this.store.viewMode === 'edit'
                && this.store.currentMapType === MapType.GRAPH
                && this.store.currentTool === ToolType.SELECT
                && this.algorithm === null
              const graphEdit = this.store.viewMode === 'edit'
                && this.store.currentMapType === MapType.GRAPH
                && this.store.currentTool === ToolType.GRAPH_EDIT
                && this.algorithm === null
              const graphPath = this.store.viewMode === 'edit'
                && this.store.currentMapType === MapType.GRAPH
                && this.store.currentTool === ToolType.GRAPH_PATH
                && this.algorithm === null
              if (!editGrid && !editGraph && !graphSelect && !graphEdit && !graphPath) {
                return
              }
              if (event.type === TouchType.Down) {
                if ((graphSelect || graphPath) && this.graphLinking && this.graphLinkSourceId > 0) {
                  const v = this.pickGraphVertexAtPoint(t.x, t.y)
                  if (!v) {
                    this.stopGraphLinking()
                    return
                  }
                  const node = this.store.getGraphNodeAt(v.row, v.col)
                  if (!node) {
                    this.stopGraphLinking()
                    return
                  }
                  if (node.id !== this.graphLinkSourceId) {
                    this.store.addGraphEdge(this.graphLinkSourceId, node.id)
                    this.store.selectGraphNodeAt(v.row, v.col)
                  }
                  this.stopGraphLinking()
                  return
                }

                if (graphPath) {
                  const v = this.pickGraphVertexAtPoint(t.x, t.y)
                  if (!v) {
                    this.stopGraphLinking()
                    return
                  }
                  const node = this.store.getGraphNodeAt(v.row, v.col)
                  if (!node) {
                    this.stopGraphLinking()
                    this.store.clearGraphSelection()
                    return
                  }
                  this.store.selectGraphNodeAt(v.row, v.col)
                  this.startGraphLinking(node.id, t.x, t.y)
                  return
                }

                if (graphSelect || graphEdit) {
                  const v = this.pickGraphVertexAtPoint(t.x, t.y)
                  if (!v) {
                    return
                  }
                  const node = this.store.getGraphNodeAt(v.row, v.col)
                  if (!node) {
                    this.store.clearGraphSelection()
                    this.store.closeGraphEditMenu()
                    this.stopGraphLinking()
                    this.graphDragCandidate = false
                    this.graphDragNodeId = -1
                    this.graphDragMoved = false
                    this.graphToggleOnUp = false
                    return
                  }
                  const sameSelected = this.store.graphSelectedNodeId === node.id
                  this.store.selectGraphNodeAt(v.row, v.col)
                  this.graphDragCandidate = true
                  this.graphDragNodeId = node.id
                  this.graphDragStartX = t.x
                  this.graphDragStartY = t.y
                  this.graphDragMoved = false
                  this.graphToggleOnUp = sameSelected
                  return
                }
                if (editGraph && this.store.currentTool === ToolType.GRAPH_ERASER) {
                  const edgeId = this.pickGraphEdgeAtPoint(t.x, t.y)
                  if (edgeId > 0) {
                    this.store.removeGraphEdgeById(edgeId)
                    return
                  }
                }
                this.painting = true
                this.lastPaintKey = ''
                if (editGrid) {
                  this.applyAtPoint(t.x, t.y)
                } else {
                  this.applyGraphAtPoint(t.x, t.y)
                }
                return
              }
              if (event.type === TouchType.Move) {
                if ((graphSelect || graphPath) && this.graphLinking) {
                  this.updateGraphLinkPreview(t.x, t.y)
                  return
                }
                if (graphSelect || graphEdit) {
                  if (!this.graphDragCandidate || this.graphDragNodeId <= 0) {
                    return
                  }
                  const dx = t.x - this.graphDragStartX
                  const dy = t.y - this.graphDragStartY
                  if (!this.graphDragMoved) {
                    if (dx * dx + dy * dy > 9) {
                      this.graphDragMoved = true
                      this.graphDragging = true
                    } else {
                      return
                    }
                  }
                  const v = this.pickGraphVertexAtPointLoose(t.x, t.y)
                  if (!v) {
                    return
                  }
                  this.store.moveGraphNodeTo(this.graphDragNodeId, v.row, v.col)
                  return
                }
                if (this.painting) {
                  if (editGrid) {
                    this.applyAtPoint(t.x, t.y)
                  } else {
                    this.applyGraphAtPoint(t.x, t.y)
                  }
                }
                return
              }
              if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                if (graphSelect || graphEdit) {
                  if (this.graphDragCandidate && !this.graphDragMoved && this.graphToggleOnUp && this.graphDragNodeId > 0) {
                    if (graphSelect) {
                      this.startGraphLinking(this.graphDragNodeId, t.x, t.y)
                    } else {
                      this.store.openGraphEditMenu()
                    }
                  }
                  this.graphDragCandidate = false
                  this.graphDragNodeId = -1
                  this.graphDragMoved = false
                  this.graphDragging = false
                  this.graphToggleOnUp = false
                  return
                }
                this.painting = false
                this.lastPaintKey = ''
              }
            })
          }
          .scrollable((this.store.currentMapType === MapType.GRAPH || this.painting || this.graphDragging || this.graphLinking) ? ScrollDirection.None : ScrollDirection.Vertical)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.None)
          .onDidScroll(() => {
            this.scrollY = this.verticalScroller.currentOffset().yOffset
          })
        }
        .scrollable((this.store.currentMapType === MapType.GRAPH || this.painting || this.graphDragging || this.graphLinking) ? ScrollDirection.None : ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.None)
        .onDidScroll(() => {
          this.scrollX = this.horizontalScroller.currentOffset().xOffset
        })

        if (this.store.currentMapType !== MapType.GRAPH) {
          ScrollBar({ scroller: this.verticalScroller, direction: ScrollBarDirection.Vertical, state: BarState.On })
            .width(10)
            .height('100%')
            .position({ right: 0 })

          ScrollBar({ scroller: this.horizontalScroller, direction: ScrollBarDirection.Horizontal, state: BarState.On })
            .width('100%')
            .height(10)
            .position({ bottom: 0 })
        } else {
          this.GraphPanBars()
        }

        this.LegendOverlay()

        if (this.algorithm === null) {
          Stack() {
            Column({ space: 0 }) {
              ForEach(MINIMAP_INDICES, (r: number) => {
                Row({ space: 0 }) {
                  ForEach(MINIMAP_INDICES, (c: number) => {
                    Column()
                      .width(MINIMAP_SIZE / MINIMAP_CELLS)
                      .height(MINIMAP_SIZE / MINIMAP_CELLS)
                      .backgroundColor(this.getMinimapCellColorAt(r, c))
                  }, (_: number, idx: number) => `${this.store.mapVersion}-${r}-${idx}`)
                }
              }, (item: number) => `${this.store.mapVersion}-${item}`)
            }

            Column()
              .width(this.getMinimapViewRect().w)
              .height(this.getMinimapViewRect().h)
              .position({ x: this.getMinimapViewRect().x, y: this.getMinimapViewRect().y })
              .border({ width: 1, color: this.store.getColor('navix_accent_highlight') })
              .backgroundColor(Color.Transparent)
          }
          .width(MINIMAP_SIZE)
          .height(MINIMAP_SIZE)
          .borderRadius(6)
          .border({ width: 1, color: this.store.getColor('navix_border_color') })
          .backgroundColor(this.store.getColor('navix_bg_canvas'))
          .shadow({ radius: 12, color: '#33000000', offsetX: 0, offsetY: 4 })
          .clip(true)
          .position({ x: this.minimapX, y: this.minimapY })
          .gesture(
            GestureGroup(GestureMode.Exclusive,
              PanGesture({ direction: PanDirection.All, distance: 1 })
                .onActionStart((_event?: GestureEvent) => {
                  this.minimapDragging = true
                  this.minimapDragStartX = this.minimapX
                  this.minimapDragStartY = this.minimapY
                })
                .onActionUpdate((event?: GestureEvent) => {
                  if (!event) {
                    return
                  }
                  this.minimapX = this.minimapDragStartX + event.offsetX
                  this.minimapY = this.minimapDragStartY + event.offsetY
                  this.clampMinimapPosition()
                })
                .onActionEnd((_event?: GestureEvent) => {
                  this.minimapDragging = false
                }),
              TapGesture({ count: 1, fingers: 1 })
                .onAction((event?: GestureEvent) => {
                  if (!event || !event.tapLocation) {
                    return
                  }
                  if (this.minimapDragging) {
                    return
                  }
                  this.jumpToMinimapPoint(event.tapLocation.x, event.tapLocation.y)
                })
            )
          )
        }
      }
      .width('100%')
      .height('100%')
      .onAreaChange((_oldValue: Area, newValue: Area) => {
        const w = typeof newValue.width === 'number' ? newValue.width : Number.parseFloat(newValue.width as string)
        const h = typeof newValue.height === 'number' ? newValue.height : Number.parseFloat(newValue.height as string)
        this.canvasWidth = Number.isFinite(w) ? w : 0
        this.canvasHeight = Number.isFinite(h) ? h : 0
        this.ensureMinimapPositionInitialized()
      })
    }
    .layoutWeight(1)
    .height('100%')
    .alignItems(HorizontalAlign.Center)
    .justifyContent(FlexAlign.Center)
  }
}
