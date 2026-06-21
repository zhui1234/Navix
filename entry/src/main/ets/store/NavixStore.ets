import {
  GridPos,
  GraphNode,
  GraphEdge,
  NodeType,
  MapData,
  LeftPanelState,
  RightPanelState,
  ToolType,
  AlgorithmType,
  AlgorithmSpec,
  HeuristicType,
  MapType,
  NavixParams,
  HeatmapConfig,
  VisualizationMode
} from '../models/MapTypes'
import { GridMapFromMapData, PathfindingOptions, PathfindingResult } from '../algorithms/PathfindingTypes'
import { AStarPathfinder } from '../algorithms/AStar'
import { DijkstraPathfinder } from '../algorithms/Dijkstra'
import { BFSPathfinder } from '../algorithms/BFS'
import { DFSPathfinder } from '../algorithms/DFS'
import { GreedyBFSPathfinder } from '../algorithms/GreedyBFS'
import { IDAStarPathfinder } from '../algorithms/IDAStar'
import { DStarLitePathfinder, DStarLitePlanner } from '../algorithms/DStarLite'
import { ThetaStarPathfinder } from '../algorithms/ThetaStar'
import { RRTPathfinder } from '../algorithms/RRT'
import { PRMPathfinder } from '../algorithms/PRM'
import { GraphAStarPathfinder, GraphBFSPathfinder, GraphDFSPathfinder, GraphDijkstraPathfinder, GraphGreedyBFSPathfinder, GraphSearchResult } from '../algorithms/GraphSearch'
import { MapIO } from '../utils/MapIO'

export class AlgorithmCompareResult {
  algoId: string
  implemented: boolean
  found: boolean
  cost: number
  exploredCount: number
  pathLength: number
  elapsedMs: number
  exploredMask: boolean[]
  pathMask: boolean[]
  pathIds: number[]
  graphExploredIds: number[]
  graphPathIds: number[]

  constructor(algoId: string, implemented: boolean, found: boolean, cost: number, exploredCount: number, pathLength: number, elapsedMs: number, exploredMask: boolean[], pathMask: boolean[], pathIds: number[], graphExploredIds: number[], graphPathIds: number[]) {
    this.algoId = algoId
    this.implemented = implemented
    this.found = found
    this.cost = cost
    this.exploredCount = exploredCount
    this.pathLength = pathLength
    this.elapsedMs = elapsedMs
    this.exploredMask = exploredMask
    this.pathMask = pathMask
    this.pathIds = pathIds
    this.graphExploredIds = graphExploredIds
    this.graphPathIds = graphPathIds
  }
}

@ObservedV2
export class NavixStore {
  @Trace currentTool: ToolType | null = null
  @Trace currentAlgorithm: AlgorithmType | null = null
  @Trace selectedAlgorithms: AlgorithmSpec[] = []
  @Trace compareResults: AlgorithmCompareResult[] = []
  @Trace compareVersion: number = 0
  @Trace currentMapType: MapType = MapType.GRID

  @Trace leftPanelState: LeftPanelState = LeftPanelState.COLLAPSED
  @Trace rightPanelState: RightPanelState = RightPanelState.COLLAPSED

  @Trace mapData: MapData = this.createEmptyMap(20, 20)
  @Trace mapVersion: number = 0
  @Trace graphNodes: GraphNode[] = []
  @Trace graphEdges: GraphEdge[] = []
  @Trace graphSelectedNodeId: number = -1
  @Trace graphStartNodeId: number = -1
  @Trace graphEndNodeId: number = -1
  @Trace graphMatrixDialogOpen: boolean = false
  @Trace graphMatrixN: number = 4
  @Trace graphMatrixCells: string[] = new Array<string>(16).fill('0')
  @Trace graphMatrixLayout: 'grid' | 'circle' | 'scatter' = 'grid'
  @Trace graphNextNodeId: number = 1
  @Trace graphNextEdgeId: number = 1
  @Trace graphSelectedShowLabel: boolean = false
  @Trace graphEditMenuOpen: boolean = false
  @Trace graphEditDialogOpen: boolean = false
  @Trace graphEditTargetId: number = -1
  @Trace graphEditLabelText: string = ''
  @Trace graphEditColor: string = ''
  @Trace graphEditSize: number = 6
  @Trace graphVisualRows: number = 20
  @Trace graphVisualCols: number = 20
  @Trace canvasZoomPercent: number = 100
  @Trace theme: 'light' | 'dark' = 'light'
  @Trace viewMode: 'edit' | 'present' = 'edit'
  @Trace settingsMenuOpen: boolean = false
  @Trace centerDialog: 'none' | 'settings' | 'theme' | 'view' | 'usage' | 'shortcuts' | 'about' = 'none'
  @Trace titleMenuExpanded: boolean = false
  @Trace titleMenuActive: 'none' | 'file' | 'tools' | 'algorithms' | 'map' | 'help' = 'none'
  @Trace params: NavixParams = {
    gridRows: 20,
    gridCols: 20,
    cellSize: 30,
    backgroundColor: '',
    gridLineColor: '',
    showGridLines: true,
    graphNodeRadius: 6,
    graphNodeColor: '',
    graphEdgeColor: '',
    graphEdgeDirection: 'directed',
    theme: 'light',
    heuristicType: 'manhattan',
    allowDiagonal: false,
    heuristicWeight: 1.0,
    animationSpeed: 50
  }
  @Trace heatmapConfig: HeatmapConfig = {
    type: 'search',
    gradient: 'blue-green-red',
    opacity: 0.5,
    blendMode: 'normal',
    realtimeUpdate: true,
    showLegend: true
  }
  @Trace startPos: GridPos | null = null
  @Trace endPos: GridPos | null = null
  @Trace selectedCell: GridPos | null = null
  @Trace selectedCellMenuOpen: boolean = false
  @Trace searchedNodes: number = 0
  @Trace pathLength: number = 0
  @Trace elapsedTime: number = 0
  @Trace statusText: string = '就绪'
  @Trace searchSteps: GridPos[][] = []
  @Trace currentStep: number = 0
  @Trace obstacleCount: number = 0
  @Trace idaStarWeights: number[] = [0.5, 1.0, 1.5, 2.0]
  @Trace visualizationMode: VisualizationMode = VisualizationMode.NONE
  @Trace visualizationAlgorithmId: string | null = null
  @Trace visualizationClosedMask: boolean[] = []
  @Trace visualizationPathMask: boolean[] = []
  @Trace visualizationCurrentId: number = -1
  @Trace visualizationFound: boolean = false
  @Trace visualizationPlaying: boolean = false

  private visualizationExploredIds: number[] = []
  private visualizationPathIds: number[] = []
  private visualizationTimerId: number = -1
  private dStarLitePlanner: DStarLitePlanner | null = null
  private dStarLitePendingCells: GridPos[] = []
  private dStarLitePendingStart: GridPos | null = null
  private dStarLitePendingGoal: GridPos | null = null

  private createEmptyMap(rows: number, cols: number): MapData {
    const grid: NodeType[][] = []
    for (let i = 0; i < rows; i++) {
      grid[i] = []
      for (let j = 0; j < cols; j++) {
        grid[i][j] = NodeType.EMPTY
      }
    }
    return { grid, rows, cols }
  }

  private computeObstacleCount(): number {
    if (this.currentMapType !== MapType.GRID) {
      return 0
    }
    let count = 0
    for (let i = 0; i < this.mapData.rows; i++) {
      for (let j = 0; j < this.mapData.cols; j++) {
        if (this.mapData.grid[i][j] === NodeType.OBSTACLE) {
          count++
        }
      }
    }
    return count
  }

  getObstacleCount(): number {
    return this.obstacleCount
  }

  getMapTypeName(mapType: MapType): string {
    if (mapType === MapType.GRID) {
      return '栅格'
    }
    if (mapType === MapType.GRAPH) {
      return '关系图'
    }
    if (mapType === MapType.MAP_2D5) {
      return '2.5D'
    }
    if (mapType === MapType.MAP_3D) {
      return '3D'
    }
    return `${mapType}`
  }

  setTool(tool: ToolType): void {
    if (this.currentTool === tool) {
      this.currentTool = null
      this.selectedCell = null
      this.selectedCellMenuOpen = false
    } else {
      this.currentTool = tool
      if (tool !== ToolType.SELECT) {
        this.selectedCell = null
        this.selectedCellMenuOpen = false
      }
    }
  }

  openSettingsMenu(): void {
    this.settingsMenuOpen = true
  }

  closeSettingsMenu(): void {
    this.settingsMenuOpen = false
  }

  openCenterDialog(type: 'settings' | 'theme' | 'view' | 'usage' | 'shortcuts' | 'about'): void {
    this.centerDialog = type
  }

  closeCenterDialog(): void {
    this.centerDialog = 'none'
  }

  toggleTitleMenuExpanded(): void {
    const next = !this.titleMenuExpanded
    this.titleMenuExpanded = next
    if (!next) {
      this.titleMenuActive = 'none'
    }
  }

  openTitleMenu(menu: 'file' | 'tools' | 'algorithms' | 'map' | 'help'): void {
    this.titleMenuExpanded = true
    this.titleMenuActive = menu
  }

  closeTitleMenu(): void {
    this.titleMenuActive = 'none'
  }

  setTheme(theme: 'light' | 'dark'): void {
    this.theme = theme
    this.updateParams({ theme })
  }

  setViewMode(mode: 'edit' | 'present'): void {
    if (this.viewMode === mode) {
      return
    }
    this.viewMode = mode
    if (mode === 'present') {
      this.leftPanelState = LeftPanelState.COLLAPSED
      this.rightPanelState = RightPanelState.COLLAPSED
      this.currentTool = null
      this.selectedCell = null
      this.selectedCellMenuOpen = false
    }
  }

  setAlgorithm(algo: AlgorithmType): void {
    if (this.currentAlgorithm === algo) {
      this.currentAlgorithm = null
    } else {
      this.currentAlgorithm = algo
    }
  }

  formatHeuristicName(type: HeuristicType): string {
    if (type === 'manhattan') {
      return 'Manhattan'
    }
    if (type === 'euclidean') {
      return 'Euclidean'
    }
    if (type === 'chebyshev') {
      return 'Chebyshev'
    }
    return 'Octile'
  }

  formatWeight(weight: number): string {
    if (!Number.isFinite(weight)) {
      return '1.00'
    }
    return weight.toFixed(2)
  }

  getDefaultIDAStarWeight(): number {
    const prev = this.idaStarWeights
    if (prev.length === 0) {
      return 1.0
    }
    for (let i = 0; i < prev.length; i++) {
      if (Math.abs(prev[i] - 1.0) < 1e-6) {
        return prev[i]
      }
    }
    return prev[0]
  }

  createAStarSpec(heuristicType: HeuristicType): AlgorithmSpec {
    return { id: `astar-${heuristicType}`, type: AlgorithmType.ASTAR, heuristicType: heuristicType }
  }

  createIDAStarSpec(weight: number): AlgorithmSpec {
    const w = this.formatWeight(weight)
    return { id: `ida-${w}`, type: AlgorithmType.IDA_STAR, weight: Number(w) }
  }

  createSimpleSpec(type: AlgorithmType): AlgorithmSpec {
    return { id: `algo-${type}`, type: type }
  }

  addIDAStarWeight(weight: number): void {
    if (!Number.isFinite(weight) || weight <= 0 || weight > 10) {
      this.statusText = '权重范围: (0, 10]'
      return
    }
    const w = Number(this.formatWeight(weight))
    const prev = this.idaStarWeights
    for (let i = 0; i < prev.length; i++) {
      if (Math.abs(prev[i] - w) < 1e-6) {
        return
      }
    }
    const next: number[] = []
    for (let i = 0; i < prev.length; i++) {
      next.push(prev[i])
    }
    next.push(w)
    next.sort((a: number, b: number) => a - b)
    this.idaStarWeights = next
  }

  isSelectedAlgorithm(spec: AlgorithmSpec): boolean {
    const prev = this.selectedAlgorithms
    for (let i = 0; i < prev.length; i++) {
      if (prev[i].id === spec.id) {
        return true
      }
    }
    return false
  }

  toggleCompareAlgorithm(spec: AlgorithmSpec): void {
    const prev = this.selectedAlgorithms
    let idx = -1
    for (let i = 0; i < prev.length; i++) {
      if (prev[i].id === spec.id) {
        idx = i
        break
      }
    }
    if (idx >= 0) {
      const next: AlgorithmSpec[] = []
      for (let i = 0; i < prev.length; i++) {
        if (i !== idx) {
          next.push(prev[i])
        }
      }
      this.selectedAlgorithms = next
      this.compareResults = []
      this.compareVersion = this.compareVersion + 1
      return
    }
    if (prev.length >= 3) {
      this.statusText = '最多选择3个算法'
      return
    }
    const next: AlgorithmSpec[] = []
    for (let i = 0; i < prev.length; i++) {
      next.push(prev[i])
    }
    next.push(spec)
    this.selectedAlgorithms = next
    this.compareResults = []
    this.compareVersion = this.compareVersion + 1
  }

  getCompareResult(algoId: string): AlgorithmCompareResult | null {
    for (let i = 0; i < this.compareResults.length; i++) {
      const r = this.compareResults[i]
      if (r.algoId === algoId) {
        return r
      }
    }
    return null
  }

  getAlgorithmLabel(spec: AlgorithmSpec): string {
    if (spec.type === AlgorithmType.ASTAR) {
      const h = spec.heuristicType ? this.formatHeuristicName(spec.heuristicType) : this.formatHeuristicName(this.params.heuristicType)
      return `A* (${h})`
    }
    if (spec.type === AlgorithmType.IDA_STAR) {
      const w = spec.weight !== undefined ? this.formatWeight(spec.weight) : this.formatWeight(this.params.heuristicWeight)
      return `IDA* (w=${w})`
    }
    return this.getAlgorithmName(spec.type)
  }

  getAlgorithmName(algo: AlgorithmType): string {
    if (algo === AlgorithmType.ASTAR) {
      return 'A*'
    }
    if (algo === AlgorithmType.DIJKSTRA) {
      return 'Dijkstra'
    }
    if (algo === AlgorithmType.BFS) {
      return 'BFS'
    }
    if (algo === AlgorithmType.DFS) {
      return 'DFS'
    }
    if (algo === AlgorithmType.GREEDY_BFS) {
      return '贪心BFS'
    }
    if (algo === AlgorithmType.IDA_STAR) {
      return 'IDA*'
    }
    if (algo === AlgorithmType.DSTAR_LITE) {
      return 'D* Lite'
    }
    if (algo === AlgorithmType.THETA_STAR) {
      return 'Theta*'
    }
    if (algo === AlgorithmType.RRT) {
      return 'RRT'
    }
    if (algo === AlgorithmType.PRM) {
      return 'PRM'
    }
    return `${algo}`
  }

  getAlgorithmShortcut(algo: AlgorithmType): string {
    if (algo === AlgorithmType.ASTAR) {
      return '1'
    }
    if (algo === AlgorithmType.IDA_STAR) {
      return '2'
    }
    if (algo === AlgorithmType.DIJKSTRA) {
      return '3'
    }
    if (algo === AlgorithmType.BFS) {
      return '4'
    }
    if (algo === AlgorithmType.DFS) {
      return '5'
    }
    if (algo === AlgorithmType.GREEDY_BFS) {
      return '6'
    }
    if (algo === AlgorithmType.DSTAR_LITE) {
      return '7'
    }
    if (algo === AlgorithmType.THETA_STAR) {
      return '8'
    }
    if (algo === AlgorithmType.RRT) {
      return '9'
    }
    if (algo === AlgorithmType.PRM) {
      return '0'
    }
    return ''
  }

  private colorHash(id: string): number {
    let h = 0
    for (let i = 0; i < id.length; i++) {
      h = (h * 31 + id.charCodeAt(i)) >>> 0
    }
    return h
  }

  getAlgorithmPathColor(spec: AlgorithmSpec): string {
    if (spec.type === AlgorithmType.ASTAR) {
      if (spec.heuristicType === 'manhattan') {
        return '#3B82F6'
      }
      if (spec.heuristicType === 'euclidean') {
        return '#0EA5E9'
      }
      if (spec.heuristicType === 'chebyshev') {
        return '#6366F1'
      }
      return '#2563EB'
    }
    if (spec.type === AlgorithmType.DIJKSTRA) {
      return '#F97316'
    }
    if (spec.type === AlgorithmType.DSTAR_LITE) {
      return '#0F766E'
    }
    if (spec.type === AlgorithmType.THETA_STAR) {
      return '#0891B2'
    }
    if (spec.type === AlgorithmType.RRT) {
      return '#EA580C'
    }
    if (spec.type === AlgorithmType.PRM) {
      return '#0E7490'
    }
    if (spec.type === AlgorithmType.BFS) {
      return '#22C55E'
    }
    if (spec.type === AlgorithmType.DFS) {
      return '#A855F7'
    }
    if (spec.type === AlgorithmType.GREEDY_BFS) {
      return '#14B8A6'
    }
    if (spec.type === AlgorithmType.IDA_STAR) {
      const palette: string[] = ['#EF4444', '#DC2626', '#F43F5E', '#FB7185', '#E11D48']
      return palette[this.colorHash(spec.id) % palette.length]
    }
    return '#64748B'
  }

  getAlgorithmSpecById(id: string): AlgorithmSpec | null {
    for (let i = 0; i < this.selectedAlgorithms.length; i++) {
      const s = this.selectedAlgorithms[i]
      if (s.id === id) {
        return s
      }
    }
    return null
  }

  runCompare(): void {
    if (this.selectedAlgorithms.length === 0) {
      this.statusText = '请选择算法'
      return
    }
    if (this.currentMapType === MapType.GRID) {
      if (!this.startPos || !this.endPos) {
        this.statusText = '请先设置起点与终点'
        return
      }
      const map = new GridMapFromMapData(this.mapData)
      const n = this.mapData.rows * this.mapData.cols
      const results: AlgorithmCompareResult[] = []
      for (let i = 0; i < this.selectedAlgorithms.length; i++) {
        const spec = this.selectedAlgorithms[i]
        let res: PathfindingResult | null = null
        let elapsedMs: number = 0
        const heuristicType = spec.type === AlgorithmType.ASTAR && spec.heuristicType ? spec.heuristicType : this.params.heuristicType
        const heuristicWeight = spec.type === AlgorithmType.IDA_STAR && spec.weight !== undefined ? spec.weight : (spec.type === AlgorithmType.DSTAR_LITE ? 1.0 : this.params.heuristicWeight)
        const opts: PathfindingOptions = {
          allowDiagonal: this.params.allowDiagonal,
          heuristicType: heuristicType,
          heuristicWeight: heuristicWeight
        }
        if (spec.type === AlgorithmType.ASTAR) {
          const t0 = Date.now()
          res = new AStarPathfinder().findPath(map, this.startPos, this.endPos, opts)
          elapsedMs = Date.now() - t0
        } else if (spec.type === AlgorithmType.DIJKSTRA) {
          const t0 = Date.now()
          res = new DijkstraPathfinder().findPath(map, this.startPos, this.endPos, opts)
          elapsedMs = Date.now() - t0
        } else if (spec.type === AlgorithmType.DSTAR_LITE) {
          const t0 = Date.now()
          res = new DStarLitePathfinder().findPath(map, this.startPos, this.endPos, opts)
          elapsedMs = Date.now() - t0
        } else if (spec.type === AlgorithmType.THETA_STAR) {
          const t0 = Date.now()
          res = new ThetaStarPathfinder().findPath(map, this.startPos, this.endPos, opts)
          elapsedMs = Date.now() - t0
        } else if (spec.type === AlgorithmType.RRT) {
          const t0 = Date.now()
          res = new RRTPathfinder().findPath(map, this.startPos, this.endPos, opts)
          elapsedMs = Date.now() - t0
        } else if (spec.type === AlgorithmType.PRM) {
          const t0 = Date.now()
          res = new PRMPathfinder().findPath(map, this.startPos, this.endPos, opts)
          elapsedMs = Date.now() - t0
        } else if (spec.type === AlgorithmType.BFS) {
          const t0 = Date.now()
          res = new BFSPathfinder().findPath(map, this.startPos, this.endPos, opts)
          elapsedMs = Date.now() - t0
        } else if (spec.type === AlgorithmType.DFS) {
          const t0 = Date.now()
          res = new DFSPathfinder().findPath(map, this.startPos, this.endPos, opts)
          elapsedMs = Date.now() - t0
        } else if (spec.type === AlgorithmType.GREEDY_BFS) {
          const t0 = Date.now()
          res = new GreedyBFSPathfinder().findPath(map, this.startPos, this.endPos, opts)
          elapsedMs = Date.now() - t0
        } else if (spec.type === AlgorithmType.IDA_STAR) {
          const t0 = Date.now()
          res = new IDAStarPathfinder().findPath(map, this.startPos, this.endPos, opts)
          elapsedMs = Date.now() - t0
        } else {
          results.push(new AlgorithmCompareResult(spec.id, false, false, 0, 0, 0, 0, new Array<boolean>(n).fill(false), new Array<boolean>(n).fill(false), [], [], []))
          continue
        }
        const exploredMask: boolean[] = new Array<boolean>(n).fill(false)
        const pathMask: boolean[] = new Array<boolean>(n).fill(false)
        for (let k = 0; k < res.explored.length; k++) {
          const p = res.explored[k]
          const id = p.row * this.mapData.cols + p.col
          if (id >= 0 && id < n) {
            exploredMask[id] = true
          }
        }
        for (let k = 0; k < res.path.length; k++) {
          const p = res.path[k]
          const id = p.row * this.mapData.cols + p.col
          if (id >= 0 && id < n) {
            pathMask[id] = true
          }
        }
        const pathIds: number[] = []
        for (let k = 0; k < res.path.length; k++) {
          const p = res.path[k]
          const id = p.row * this.mapData.cols + p.col
          if (id >= 0 && id < n) {
            pathIds.push(id)
          }
        }
        results.push(new AlgorithmCompareResult(spec.id, true, res.found, res.cost, res.explored.length, res.path.length, elapsedMs, exploredMask, pathMask, pathIds, [], []))
      }
      this.compareResults = results
      this.compareVersion = this.compareVersion + 1
      this.statusText = '对比完成'
      return
    }
    if (this.currentMapType === MapType.GRAPH) {
      if (this.graphStartNodeId <= 0 || this.graphEndNodeId <= 0) {
        this.statusText = '请先设置起点与终点'
        return
      }
      const directed = this.params.graphEdgeDirection === 'directed'
      const results: AlgorithmCompareResult[] = []
      for (let i = 0; i < this.selectedAlgorithms.length; i++) {
        const spec = this.selectedAlgorithms[i]
        let res: GraphSearchResult | null = null
        let elapsedMs: number = 0
        const heuristicType = spec.type === AlgorithmType.ASTAR && spec.heuristicType ? spec.heuristicType : this.params.heuristicType
        const opts: PathfindingOptions = {
          allowDiagonal: false,
          heuristicType: heuristicType,
          heuristicWeight: this.params.heuristicWeight
        }
        if (spec.type === AlgorithmType.ASTAR) {
          const t0 = Date.now()
          res = new GraphAStarPathfinder().findPath(this.graphNodes, this.graphEdges, this.graphStartNodeId, this.graphEndNodeId, opts, directed, heuristicType)
          elapsedMs = Date.now() - t0
        } else if (spec.type === AlgorithmType.DIJKSTRA) {
          const t0 = Date.now()
          res = new GraphDijkstraPathfinder().findPath(this.graphNodes, this.graphEdges, this.graphStartNodeId, this.graphEndNodeId, opts, directed)
          elapsedMs = Date.now() - t0
        } else if (spec.type === AlgorithmType.BFS) {
          const t0 = Date.now()
          res = new GraphBFSPathfinder().findPath(this.graphNodes, this.graphEdges, this.graphStartNodeId, this.graphEndNodeId, opts, directed)
          elapsedMs = Date.now() - t0
        } else if (spec.type === AlgorithmType.DFS) {
          const t0 = Date.now()
          res = new GraphDFSPathfinder().findPath(this.graphNodes, this.graphEdges, this.graphStartNodeId, this.graphEndNodeId, opts, directed)
          elapsedMs = Date.now() - t0
        } else if (spec.type === AlgorithmType.GREEDY_BFS) {
          const t0 = Date.now()
          res = new GraphGreedyBFSPathfinder().findPath(this.graphNodes, this.graphEdges, this.graphStartNodeId, this.graphEndNodeId, opts, directed, heuristicType)
          elapsedMs = Date.now() - t0
        } else {
          results.push(new AlgorithmCompareResult(spec.id, false, false, 0, 0, 0, 0, [], [], [], [], []))
          continue
        }
        results.push(new AlgorithmCompareResult(spec.id, true, res.found, res.cost, res.exploredIds.length, res.pathIds.length, elapsedMs, [], [], [], res.exploredIds, res.pathIds))
      }
      this.compareResults = results
      this.compareVersion = this.compareVersion + 1
      this.statusText = '对比完成'
      return
    }
    this.statusText = '当前地图类型暂不支持对比'
  }

  getCompareNodeType(algoId: string, row: number, col: number, base: NodeType): NodeType {
    const result = this.getCompareResult(algoId)
    if (!result) {
      return base
    }
    if (base === NodeType.START || base === NodeType.END || base === NodeType.OBSTACLE) {
      return base
    }
    const id = row * this.mapData.cols + col
    if (id < 0 || id >= result.pathMask.length) {
      return base
    }
    if (result.pathMask[id]) {
      return NodeType.PATH
    }
    if (result.exploredMask[id]) {
      return NodeType.EXPLORED
    }
    return base
  }

  setCanvasZoomPercent(percent: number): void {
    const safePercent = percent < 10 ? 10 : (percent > 300 ? 300 : percent)
    this.canvasZoomPercent = safePercent
  }

  setMapType(mapType: MapType): void {
    if (this.currentMapType === mapType) {
      return
    }
    this.currentMapType = mapType
    if (mapType === MapType.GRAPH) {
      this.startPos = null
      this.endPos = null
      this.selectedCell = null
      this.selectedCellMenuOpen = false
      this.setGraphSelectedId(-1)
      this.graphEditMenuOpen = false
      this.graphEditDialogOpen = false
      this.graphEditTargetId = -1
      if (this.currentTool === null
        || this.currentTool === ToolType.START
        || this.currentTool === ToolType.END
        || this.currentTool === ToolType.OBSTACLE
        || this.currentTool === ToolType.ERASER
        || this.currentTool === ToolType.RANDOM_OBSTACLE
        || this.currentTool === ToolType.RANDOM_STARTING
        || this.currentTool === ToolType.RANDOM_FINISHING) {
        this.currentTool = ToolType.SELECT
      }
      if (!this.params.showGridLines) {
        this.updateParams({ showGridLines: true })
      }
      if (!Number.isFinite(this.graphVisualRows) || this.graphVisualRows <= 0) {
        this.graphVisualRows = Math.max(20, this.mapData.rows)
      }
      if (!Number.isFinite(this.graphVisualCols) || this.graphVisualCols <= 0) {
        this.graphVisualCols = Math.max(20, this.mapData.cols)
      }
      if (this.visualizationMode !== VisualizationMode.NONE) {
        this.clearVisualization()
      }
      this.compareResults = []
      this.compareVersion = this.compareVersion + 1
      this.statusText = '关系图就绪'
    } else {
      if (this.currentTool === ToolType.GRAPH_NODE || this.currentTool === ToolType.GRAPH_ERASER || this.currentTool === ToolType.GRAPH_GENERATE || this.currentTool === ToolType.GRAPH_EDIT) {
        this.currentTool = null
      }
      this.setGraphSelectedId(-1)
      this.graphEditMenuOpen = false
      this.graphEditDialogOpen = false
      this.graphEditTargetId = -1
    }
    this.markMapChanged()
    this.obstacleCount = this.computeObstacleCount()
  }

  toggleLeftPanel(panelId: LeftPanelState) {
    if (this.leftPanelState === panelId) {
      this.leftPanelState = LeftPanelState.COLLAPSED
    } else {
      this.leftPanelState = panelId
    }
  }

  toggleRightPanel(state: RightPanelState): void {
    const prev = this.rightPanelState
    if (this.rightPanelState === state) {
      this.rightPanelState = RightPanelState.COLLAPSED
    } else {
      this.rightPanelState = state
    }
    if (prev === RightPanelState.VISUALIZATION && this.rightPanelState !== RightPanelState.VISUALIZATION) {
      this.clearVisualization()
    }
  }

  updateParams(partial: Partial<NavixParams>): void {
    const prev = this.params
    const next: NavixParams = {
      gridRows: partial.gridRows !== undefined ? partial.gridRows : prev.gridRows,
      gridCols: partial.gridCols !== undefined ? partial.gridCols : prev.gridCols,
      cellSize: partial.cellSize !== undefined ? partial.cellSize : prev.cellSize,
      backgroundColor: partial.backgroundColor !== undefined ? partial.backgroundColor : prev.backgroundColor,
      gridLineColor: partial.gridLineColor !== undefined ? partial.gridLineColor : prev.gridLineColor,
      showGridLines: partial.showGridLines !== undefined ? partial.showGridLines : prev.showGridLines,
      graphNodeRadius: partial.graphNodeRadius !== undefined ? partial.graphNodeRadius : prev.graphNodeRadius,
      graphNodeColor: partial.graphNodeColor !== undefined ? partial.graphNodeColor : prev.graphNodeColor,
      graphEdgeColor: partial.graphEdgeColor !== undefined ? partial.graphEdgeColor : prev.graphEdgeColor,
      graphEdgeDirection: partial.graphEdgeDirection !== undefined ? partial.graphEdgeDirection : prev.graphEdgeDirection,
      theme: partial.theme !== undefined ? partial.theme : prev.theme,
      heuristicType: partial.heuristicType !== undefined ? partial.heuristicType : prev.heuristicType,
      allowDiagonal: partial.allowDiagonal !== undefined ? partial.allowDiagonal : prev.allowDiagonal,
      heuristicWeight: partial.heuristicWeight !== undefined ? partial.heuristicWeight : prev.heuristicWeight,
      animationSpeed: partial.animationSpeed !== undefined ? partial.animationSpeed : prev.animationSpeed
    }
    this.params = next
    if (next.allowDiagonal !== prev.allowDiagonal) {
      if (this.compareResults.length > 0) {
        this.compareResults = []
        this.compareVersion = this.compareVersion + 1
      }
      if (this.visualizationMode !== VisualizationMode.NONE) {
        this.clearVisualization()
      }
    }
  }

  updateHeatmapConfig(partial: Partial<HeatmapConfig>): void {
    const prev = this.heatmapConfig
    this.heatmapConfig = {
      type: partial.type !== undefined ? partial.type : prev.type,
      gradient: partial.gradient !== undefined ? partial.gradient : prev.gradient,
      opacity: partial.opacity !== undefined ? partial.opacity : prev.opacity,
      blendMode: partial.blendMode !== undefined ? partial.blendMode : prev.blendMode,
      realtimeUpdate: partial.realtimeUpdate !== undefined ? partial.realtimeUpdate : prev.realtimeUpdate,
      showLegend: partial.showLegend !== undefined ? partial.showLegend : prev.showLegend
    }
  }

  private ensureGraphVisualBounds(row: number, col: number): void {
    if (row < 0 || col < 0) {
      return
    }
    const pad = 4
    const nextRows = row + pad > this.graphVisualRows ? row + pad : this.graphVisualRows
    const nextCols = col + pad > this.graphVisualCols ? col + pad : this.graphVisualCols
    if (nextRows !== this.graphVisualRows) {
      this.graphVisualRows = nextRows
    }
    if (nextCols !== this.graphVisualCols) {
      this.graphVisualCols = nextCols
    }
  }

  private findGraphNodeIndex(row: number, col: number): number {
    let low = 0
    let high = this.graphNodes.length - 1
    while (low <= high) {
      const mid = low + Math.floor((high - low) / 2)
      const n = this.graphNodes[mid]
      if (n.position.row === row) {
        if (n.position.col === col) {
          return mid
        }
        if (n.position.col < col) {
          low = mid + 1
        } else {
          high = mid - 1
        }
      } else if (n.position.row < row) {
        low = mid + 1
      } else {
        high = mid - 1
      }
    }
    return -(low + 1)
  }

  hasGraphNode(row: number, col: number): boolean {
    if (this.currentMapType !== MapType.GRAPH) {
      return false
    }
    return this.findGraphNodeIndex(row, col) >= 0
  }

  getGraphNodeAt(row: number, col: number): GraphNode | null {
    if (this.currentMapType !== MapType.GRAPH) {
      return null
    }
    const idx = this.findGraphNodeIndex(row, col)
    if (idx < 0) {
      return null
    }
    return this.graphNodes[idx]
  }

  private findGraphNodeIndexById(id: number): number {
    if (!Number.isFinite(id) || id <= 0) {
      return -1
    }
    for (let i = 0; i < this.graphNodes.length; i++) {
      if (this.graphNodes[i].id === id) {
        return i
      }
    }
    return -1
  }

  getGraphNodeById(id: number): GraphNode | null {
    if (this.currentMapType !== MapType.GRAPH) {
      return null
    }
    const idx = this.findGraphNodeIndexById(id)
    if (idx < 0) {
      return null
    }
    return this.graphNodes[idx]
  }

  getSelectedGraphNode(): GraphNode | null {
    if (this.currentMapType !== MapType.GRAPH) {
      return null
    }
    if (this.graphSelectedNodeId <= 0) {
      return null
    }
    const idx = this.findGraphNodeIndexById(this.graphSelectedNodeId)
    if (idx < 0) {
      return null
    }
    return this.graphNodes[idx]
  }

  addGraphEdge(sourceId: number, targetId: number, weight?: number): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    if (!Number.isFinite(sourceId) || !Number.isFinite(targetId)) {
      return
    }
    if (sourceId <= 0 || targetId <= 0) {
      return
    }
    if (sourceId === targetId) {
      return
    }
    if (this.findGraphNodeIndexById(sourceId) < 0 || this.findGraphNodeIndexById(targetId) < 0) {
      return
    }
    for (let i = 0; i < this.graphEdges.length; i++) {
      const e = this.graphEdges[i]
      if (e.sourceId === sourceId && e.targetId === targetId) {
        return
      }
    }
    const w = weight !== undefined && Number.isFinite(weight) && weight > 0 ? weight : 1
    const id = this.graphNextEdgeId > 0 ? this.graphNextEdgeId : 1
    const edge: GraphEdge = {
      id: id,
      label: '',
      sourceId: sourceId,
      targetId: targetId,
      sourcePort: 'center',
      targetPort: 'center',
      color: this.getDefaultGraphEdgeColor(),
      size: 2,
      weight: w
    }
    this.graphNextEdgeId = id + 1
    const next: GraphEdge[] = []
    for (let i = 0; i < this.graphEdges.length; i++) {
      next.push(this.graphEdges[i])
    }
    next.push(edge)
    this.graphEdges = next
    this.markMapChanged()
  }

  removeGraphEdgeById(id: number): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    if (!Number.isFinite(id) || id <= 0) {
      return
    }
    const next: GraphEdge[] = []
    let removed = false
    for (let i = 0; i < this.graphEdges.length; i++) {
      const e = this.graphEdges[i]
      if (e.id === id) {
        removed = true
        continue
      }
      next.push(e)
    }
    if (!removed) {
      return
    }
    this.graphEdges = next
    this.markMapChanged()
  }

  private removeGraphEdgesForNode(nodeId: number): void {
    if (this.graphEdges.length === 0) {
      return
    }
    const next: GraphEdge[] = []
    let removed = false
    for (let i = 0; i < this.graphEdges.length; i++) {
      const e = this.graphEdges[i]
      if (e.sourceId === nodeId || e.targetId === nodeId) {
        removed = true
        continue
      }
      next.push(e)
    }
    if (removed) {
      this.graphEdges = next
    }
  }

  getDefaultGraphNodeColor(): string {
    if (this.params.graphNodeColor && this.params.graphNodeColor.length > 0) {
      return this.params.graphNodeColor
    }
    return this.getColor('navix_graph_node_default')
  }

  getDefaultGraphEdgeColor(): string {
    if (this.params.graphEdgeColor && this.params.graphEdgeColor.length > 0) {
      return this.params.graphEdgeColor
    }
    return this.getColor('navix_graph_edge_default')
  }

  private getDefaultGraphNodeSize(): number {
    const v = this.params.graphNodeRadius
    return Number.isFinite(v) && v > 0 ? v : 6
  }

  shiftGraphNodes(deltaRow: number, deltaCol: number): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    if (this.graphNodes.length === 0) {
      return
    }
    if (!Number.isFinite(deltaRow) || !Number.isFinite(deltaCol)) {
      return
    }
    let dr = Math.trunc(deltaRow)
    let dc = Math.trunc(deltaCol)
    if (dr === 0 && dc === 0) {
      return
    }
    const next: GraphNode[] = []
    for (let i = 0; i < this.graphNodes.length; i++) {
      const n = this.graphNodes[i]
      const nn: GraphNode = {
        id: n.id,
        label: n.label,
        position: { row: n.position.row + dr, col: n.position.col + dc },
        color: n.color,
        size: n.size,
        isSelected: n.isSelected
      }
      next.push(nn)
      this.ensureGraphVisualBounds(nn.position.row, nn.position.col)
    }
    next.sort((a: GraphNode, b: GraphNode) => {
      if (a.position.row !== b.position.row) {
        return a.position.row - b.position.row
      }
      return a.position.col - b.position.col
    })
    this.graphNodes = next
    this.markMapChanged()
  }

  private setGraphSelectedId(id: number): void {
    const safeId = Number.isFinite(id) ? id : -1
    if (this.graphSelectedNodeId === safeId) {
      return
    }
    this.graphSelectedNodeId = safeId
    this.graphSelectedShowLabel = false
    this.graphEditMenuOpen = false
    const next: GraphNode[] = []
    for (let i = 0; i < this.graphNodes.length; i++) {
      const n = this.graphNodes[i]
      const selected = safeId > 0 && n.id === safeId
      if (n.isSelected === selected) {
        next.push(n)
      } else {
        const nn: GraphNode = {
          id: n.id,
          label: n.label,
          position: { row: n.position.row, col: n.position.col },
          color: n.color,
          size: n.size,
          isSelected: selected
        }
        next.push(nn)
      }
    }
    this.graphNodes = next
  }

  clearGraphSelection(): void {
    this.setGraphSelectedId(-1)
  }

  private setGraphStartNodeId(id: number): void {
    const safeId = Number.isFinite(id) ? id : -1
    if (safeId > 0 && this.findGraphNodeIndexById(safeId) < 0) {
      return
    }
    if (this.graphStartNodeId === safeId) {
      return
    }
    this.graphStartNodeId = safeId
    if (safeId > 0 && this.graphEndNodeId === safeId) {
      this.graphEndNodeId = -1
    }
    this.markMapChanged()
  }

  private setGraphEndNodeId(id: number): void {
    const safeId = Number.isFinite(id) ? id : -1
    if (safeId > 0 && this.findGraphNodeIndexById(safeId) < 0) {
      return
    }
    if (this.graphEndNodeId === safeId) {
      return
    }
    this.graphEndNodeId = safeId
    if (safeId > 0 && this.graphStartNodeId === safeId) {
      this.graphStartNodeId = -1
    }
    this.markMapChanged()
  }

  setGraphStartAt(row: number, col: number): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    const node = this.getGraphNodeAt(row, col)
    if (!node) {
      this.statusText = '请先添加节点'
      return
    }
    this.setGraphStartNodeId(node.id)
  }

  setGraphEndAt(row: number, col: number): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    const node = this.getGraphNodeAt(row, col)
    if (!node) {
      this.statusText = '请先添加节点'
      return
    }
    this.setGraphEndNodeId(node.id)
  }

  selectGraphNodeAt(row: number, col: number): void {
    const node = this.getGraphNodeAt(row, col)
    if (!node) {
      this.setGraphSelectedId(-1)
      return
    }
    this.setGraphSelectedId(node.id)
  }

  toggleGraphSelectedLabel(): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    if (this.graphSelectedNodeId <= 0) {
      return
    }
    this.graphSelectedShowLabel = !this.graphSelectedShowLabel
  }

  moveGraphNodeTo(id: number, row: number, col: number): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    if (row < 0 || col < 0) {
      return
    }
    const idx = this.findGraphNodeIndexById(id)
    if (idx < 0) {
      return
    }
    const cur = this.graphNodes[idx]
    if (cur.position.row === row && cur.position.col === col) {
      return
    }
    const occupiedIdx = this.findGraphNodeIndex(row, col)
    if (occupiedIdx >= 0) {
      return
    }
    this.ensureGraphVisualBounds(row, col)
    const moved: GraphNode = {
      id: cur.id,
      label: cur.label,
      position: { row: row, col: col },
      color: cur.color,
      size: cur.size,
      isSelected: true
    }
    const next: GraphNode[] = []
    let inserted = false
    for (let i = 0; i < this.graphNodes.length; i++) {
      if (i === idx) {
        continue
      }
      const n = this.graphNodes[i]
      if (!inserted) {
        if (n.position.row > moved.position.row || (n.position.row === moved.position.row && n.position.col > moved.position.col)) {
          next.push(moved)
          inserted = true
        }
      }
      if (n.isSelected) {
        const nn: GraphNode = {
          id: n.id,
          label: n.label,
          position: { row: n.position.row, col: n.position.col },
          color: n.color,
          size: n.size,
          isSelected: false
        }
        next.push(nn)
      } else {
        next.push(n)
      }
    }
    if (!inserted) {
      next.push(moved)
    }
    this.graphNodes = next
    this.graphSelectedNodeId = moved.id
    this.markMapChanged()
  }

  setGraphNode(row: number, col: number, value: boolean): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    if (row < 0 || col < 0) {
      return
    }

    const idx = this.findGraphNodeIndex(row, col)
    if (value) {
      if (idx >= 0) {
        this.setGraphSelectedId(this.graphNodes[idx].id)
        return
      }
      this.ensureGraphVisualBounds(row, col)
      const insertAt = -idx - 1
      const next: GraphNode[] = []
      for (let i = 0; i < insertAt; i++) {
        next.push(this.graphNodes[i])
      }
      const id = this.graphNextNodeId > 0 ? this.graphNextNodeId : 1
      const node: GraphNode = {
        id: id,
        label: '',
        position: { row: row, col: col },
        color: this.getDefaultGraphNodeColor(),
        size: this.getDefaultGraphNodeSize(),
        isSelected: true
      }
      this.graphNextNodeId = id + 1
      next.push(node)
      for (let i = insertAt; i < this.graphNodes.length; i++) {
        const n = this.graphNodes[i]
        if (n.isSelected) {
          const nn: GraphNode = {
            id: n.id,
            label: n.label,
            position: { row: n.position.row, col: n.position.col },
            color: n.color,
            size: n.size,
            isSelected: false
          }
          next.push(nn)
        } else {
          next.push(n)
        }
      }
      this.graphNodes = next
      this.graphSelectedNodeId = node.id
      this.graphSelectedShowLabel = false
      this.graphEditMenuOpen = false
    } else {
      if (idx < 0) {
        return
      }
      const removed = this.graphNodes[idx]
      const next: GraphNode[] = []
      for (let i = 0; i < this.graphNodes.length; i++) {
        if (i !== idx) {
          next.push(this.graphNodes[i])
        }
      }
      this.graphNodes = next
      this.removeGraphEdgesForNode(removed.id)
      if (this.graphSelectedNodeId === removed.id) {
        this.setGraphSelectedId(-1)
      }
      if (this.graphStartNodeId === removed.id) {
        this.graphStartNodeId = -1
      }
      if (this.graphEndNodeId === removed.id) {
        this.graphEndNodeId = -1
      }
    }
    this.markMapChanged()
  }

  clearGraphNodes(): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    this.graphNodes = []
    this.graphEdges = []
    this.graphSelectedNodeId = -1
    this.graphStartNodeId = -1
    this.graphEndNodeId = -1
    this.graphNextNodeId = 1
    this.graphNextEdgeId = 1
    this.graphSelectedShowLabel = false
    this.graphEditMenuOpen = false
    this.graphEditDialogOpen = false
    this.markMapChanged()
  }

  private clampGraphMatrixN(n: number): number {
    if (!Number.isFinite(n)) {
      return 4
    }
    const v = Math.trunc(n)
    if (v < 1) {
      return 1
    }
    if (v > 50) {
      return 50
    }
    return v
  }

  private createZeroGraphMatrix(n: number): string[] {
    const size = n * n
    const res: string[] = []
    for (let i = 0; i < size; i++) {
      res.push('0')
    }
    return res
  }

  openGraphMatrixDialog(): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    const curN = this.graphNextNodeId > 1 ? this.graphNextNodeId - 1 : 4
    const n = this.clampGraphMatrixN(curN)
    this.graphMatrixN = n
    this.graphMatrixCells = this.createZeroGraphMatrix(n)
    this.graphMatrixDialogOpen = true
  }

  closeGraphMatrixDialog(): void {
    this.graphMatrixDialogOpen = false
  }

  setGraphMatrixNFromText(text: string): void {
    const v = Number(text)
    const n = this.clampGraphMatrixN(v)
    if (n === this.graphMatrixN && this.graphMatrixCells.length === n * n) {
      return
    }
    this.graphMatrixN = n
    this.graphMatrixCells = this.createZeroGraphMatrix(n)
  }

  setGraphMatrixCell(row: number, col: number, text: string): void {
    const n = this.graphMatrixN
    if (row < 0 || col < 0 || row >= n || col >= n) {
      return
    }
    if (row === col) {
      return
    }
    if (this.params.graphEdgeDirection === 'bidirectional' && row > col) {
      return
    }
    const idx = row * n + col
    if (idx < 0 || idx >= this.graphMatrixCells.length) {
      return
    }
    const next: string[] = []
    for (let i = 0; i < this.graphMatrixCells.length; i++) {
      if (i === idx) {
        next.push(text)
      } else {
        next.push(this.graphMatrixCells[i])
      }
    }
    this.graphMatrixCells = next
  }

  setGraphMatrixLayout(layout: string): void {
    if (layout === 'grid' || layout === 'circle' || layout === 'scatter') {
      this.graphMatrixLayout = layout
    }
  }

  randomizeGraphMatrix(maxWeight?: number, density?: number): void {
    const n = this.graphMatrixN
    if (n <= 0) {
      return
    }
    const rawMax = Number(maxWeight)
    const rawDensity = Number(density)
    const mw = Number.isFinite(rawMax) ? Math.trunc(rawMax) : 9
    const d = Number.isFinite(rawDensity) ? rawDensity : 0.35
    const maxW = mw < 1 ? 1 : (mw > 99 ? 99 : mw)
    const dens = d < 0 ? 0 : (d > 1 ? 1 : d)
    const directed = this.params.graphEdgeDirection === 'directed'
    const next: string[] = []
    for (let i = 0; i < n; i++) {
      for (let j = 0; j < n; j++) {
        if (i === j) {
          next.push('0')
          continue
        }
        if (!directed && i > j) {
          next.push('0')
          continue
        }
        if (Math.random() >= dens) {
          next.push('0')
          continue
        }
        const w = 1 + Math.floor(Math.random() * maxW)
        next.push(`${w}`)
      }
    }
    this.graphMatrixCells = next
  }

  applyGraphMatrixDialog(): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    const n = this.graphMatrixN
    if (n <= 0) {
      return
    }
    this.clearGraphNodes()
    const step = 3
    const base = 2
    const positions: GridPos[] = []
    const layout = this.graphMatrixLayout
    if (layout === 'circle') {
      const rows = Math.ceil(Math.sqrt(n))
      const centerR = base + rows * step
      const centerC = base + rows * step
      const radius = Math.max(4, Math.round(rows * step * 0.9))
      for (let i = 0; i < n; i++) {
        const ang = (Math.PI * 2 * i) / n
        const rr = Math.max(0, Math.round(centerR + Math.sin(ang) * radius))
        const cc = Math.max(0, Math.round(centerC + Math.cos(ang) * radius))
        positions.push({ row: rr, col: cc })
      }
    } else if (layout === 'scatter') {
      const unit = 1
      const side = Math.max(14, Math.ceil(Math.sqrt(n)) * step * 3)
      const bucket = Math.floor(side / unit)
      const targetMinDist = Math.max(3, step + 1)
      const targetMinDist2 = targetMinDist * targetMinDist
      const runs = 10
      const triesPerNode = 50
      let bestScore = -1
      let bestSecond = -1
      let bestPos: GridPos[] = []
      for (let run = 0; run < runs; run++) {
        const placed: GridPos[] = []
        const used: Set<string> = new Set<string>()
        let runMinDist2 = Number.POSITIVE_INFINITY
        let runSumMinDist2 = 0
        let ok = true
        for (let i = 0; i < n; i++) {
          let bestLocalR = 0
          let bestLocalC = 0
          let bestLocalMin2 = -1
          let found = false
          for (let t = 0; t < triesPerNode; t++) {
            const rr = base + Math.floor(Math.random() * bucket) * unit
            const cc = base + Math.floor(Math.random() * bucket) * unit
            const key = `${rr}_${cc}`
            if (used.has(key)) {
              continue
            }
            let min2 = Number.POSITIVE_INFINITY
            for (let k = 0; k < placed.length; k++) {
              const pr = placed[k].row
              const pc = placed[k].col
              const dr = rr - pr
              const dc = cc - pc
              const d2 = dr * dr + dc * dc
              if (d2 < min2) {
                min2 = d2
              }
              if (min2 <= bestLocalMin2) {
                break
              }
            }
            if (placed.length === 0) {
              min2 = Number.POSITIVE_INFINITY
            }
            if (!found || min2 > bestLocalMin2) {
              bestLocalMin2 = min2
              bestLocalR = rr
              bestLocalC = cc
              found = true
              if (placed.length > 0 && min2 >= targetMinDist2) {
                break
              }
            }
          }
          if (!found) {
            ok = false
            break
          }
          const key = `${bestLocalR}_${bestLocalC}`
          used.add(key)
          const p: GridPos = { row: bestLocalR, col: bestLocalC }
          placed.push(p)
          if (placed.length > 1 && Number.isFinite(bestLocalMin2) && bestLocalMin2 < Number.POSITIVE_INFINITY) {
            if (bestLocalMin2 < runMinDist2) {
              runMinDist2 = bestLocalMin2
            }
            runSumMinDist2 += bestLocalMin2
          }
        }
        if (!ok || placed.length !== n) {
          continue
        }
        const score = Number.isFinite(runMinDist2) ? runMinDist2 : 0
        const second = runSumMinDist2
        if (score > bestScore || (score === bestScore && second > bestSecond)) {
          bestScore = score
          bestSecond = second
          bestPos = placed
        }
      }
      if (bestPos.length === n) {
        for (let i = 0; i < bestPos.length; i++) {
          positions.push(bestPos[i])
        }
      } else {
        const cols = Math.ceil(Math.sqrt(n))
        for (let i = 0; i < n; i++) {
          const r = base + Math.floor(i / cols) * step
          const c = base + (i % cols) * step
          positions.push({ row: r, col: c })
        }
      }
    } else {
      const cols = Math.ceil(Math.sqrt(n))
      for (let i = 0; i < n; i++) {
        const r = base + Math.floor(i / cols) * step
        const c = base + (i % cols) * step
        positions.push({ row: r, col: c })
      }
    }
    let minRow = 0
    let maxRow = 0
    let minCol = 0
    let maxCol = 0
    for (let i = 0; i < positions.length; i++) {
      const r = positions[i].row
      const c = positions[i].col
      this.setGraphNode(r, c, true)
      if (i === 0) {
        minRow = r
        maxRow = r
        minCol = c
        maxCol = c
      } else {
        if (r < minRow) {
          minRow = r
        }
        if (r > maxRow) {
          maxRow = r
        }
        if (c < minCol) {
          minCol = c
        }
        if (c > maxCol) {
          maxCol = c
        }
      }
    }
    const centerRow = (minRow + maxRow) / 2
    const centerCol = (minCol + maxCol) / 2
    const desiredRow = this.graphVisualRows / 2
    const desiredCol = this.graphVisualCols / 2
    const dr = Math.round(desiredRow - centerRow)
    const dc = Math.round(desiredCol - centerCol)
    if (dr !== 0 || dc !== 0) {
      this.shiftGraphNodes(dr, dc)
    }
    const directed = this.params.graphEdgeDirection === 'directed'
    if (directed) {
      for (let i = 0; i < n; i++) {
        for (let j = 0; j < n; j++) {
          if (i === j) {
            continue
          }
          const idx = i * n + j
          if (idx < 0 || idx >= this.graphMatrixCells.length) {
            continue
          }
          const w = Number(this.graphMatrixCells[idx])
          if (Number.isFinite(w) && w > 0) {
            this.addGraphEdge(i + 1, j + 1, w)
          }
        }
      }
    } else {
      for (let i = 0; i < n; i++) {
        for (let j = i + 1; j < n; j++) {
          const idx1 = i * n + j
          const idx2 = j * n + i
          let w1 = 0
          let w2 = 0
          if (idx1 >= 0 && idx1 < this.graphMatrixCells.length) {
            const t1 = Number(this.graphMatrixCells[idx1])
            w1 = Number.isFinite(t1) && t1 > 0 ? t1 : 0
          }
          if (idx2 >= 0 && idx2 < this.graphMatrixCells.length) {
            const t2 = Number(this.graphMatrixCells[idx2])
            w2 = Number.isFinite(t2) && t2 > 0 ? t2 : 0
          }
          const w = w1 > w2 ? w1 : w2
          if (w > 0) {
            this.addGraphEdge(i + 1, j + 1, w)
          }
        }
      }
    }
    this.graphMatrixDialogOpen = false
    this.statusText = '已从关系矩阵生成'
  }

  openGraphEditMenu(): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    if (this.graphSelectedNodeId <= 0) {
      return
    }
    this.graphEditMenuOpen = true
  }

  closeGraphEditMenu(): void {
    this.graphEditMenuOpen = false
  }

  openGraphEditDialog(): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    if (this.graphSelectedNodeId <= 0) {
      return
    }
    const idx = this.findGraphNodeIndexById(this.graphSelectedNodeId)
    if (idx < 0) {
      return
    }
    const n = this.graphNodes[idx]
    this.graphEditTargetId = n.id
    this.graphEditLabelText = n.label
    this.graphEditColor = n.color
    this.graphEditSize = n.size
    this.graphEditDialogOpen = true
  }

  closeGraphEditDialog(): void {
    this.graphEditDialogOpen = false
    this.graphEditTargetId = -1
  }

  applyGraphEditDialog(): void {
    if (!this.graphEditDialogOpen) {
      return
    }
    const id = this.graphEditTargetId
    if (id <= 0) {
      return
    }
    const idx = this.findGraphNodeIndexById(id)
    if (idx < 0) {
      return
    }
    const prev = this.graphNodes[idx]
    const label = this.graphEditLabelText
    const color = this.graphEditColor
    const size = this.graphEditSize
    const nextNodes: GraphNode[] = []
    for (let i = 0; i < this.graphNodes.length; i++) {
      if (i === idx) {
        const n: GraphNode = {
          id: prev.id,
          label: label,
          position: { row: prev.position.row, col: prev.position.col },
          color: color,
          size: size,
          isSelected: prev.isSelected
        }
        nextNodes.push(n)
      } else {
        nextNodes.push(this.graphNodes[i])
      }
    }
    this.graphNodes = nextNodes
    this.graphEditDialogOpen = false
    this.graphEditTargetId = -1
    this.markMapChanged()
  }

  generateGraphNodes(count: number = 30): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    const safeCount = count > 0 ? count : 0
    if (safeCount === 0) {
      return
    }
    const maxRow = this.graphVisualRows
    const maxCol = this.graphVisualCols
    let added = 0
    let attempts = 0
    while (added < safeCount && attempts < safeCount * 40) {
      attempts++
      const row = Math.floor(Math.random() * (maxRow + 1))
      const col = Math.floor(Math.random() * (maxCol + 1))
      if (this.findGraphNodeIndex(row, col) >= 0) {
        continue
      }
      this.setGraphNode(row, col, true)
      added++
    }
    this.statusText = `已生成 ${added} 个节点`
  }

  applyGraphToolAt(row: number, col: number): void {
    if (this.currentMapType !== MapType.GRAPH) {
      return
    }
    if (this.currentTool === null || this.currentTool === ToolType.SELECT) {
      return
    }
    if (this.currentTool === ToolType.START) {
      this.setGraphStartAt(row, col)
      return
    }
    if (this.currentTool === ToolType.END) {
      this.setGraphEndAt(row, col)
      return
    }
    if (this.currentTool === ToolType.GRAPH_GENERATE) {
      this.generateGraphNodes()
      return
    }
    if (this.currentTool === ToolType.GRAPH_NODE) {
      this.setGraphNode(row, col, true)
      return
    }
    if (this.currentTool === ToolType.GRAPH_ERASER) {
      this.setGraphNode(row, col, false)
    }
  }

  setStartPos(pos: GridPos): void {
    this.startPos = pos
  }

  setEndPos(pos: GridPos): void {
    this.endPos = pos
  }

  markMapChanged(): void {
    this.obstacleCount = this.computeObstacleCount()
    this.mapVersion++
    if (this.compareResults.length > 0) {
      this.compareResults = []
      this.compareVersion = this.compareVersion + 1
    }
    if (this.visualizationMode !== VisualizationMode.NONE && this.visualizationAlgorithmId !== null) {
      const spec = this.getAlgorithmSpecById(this.visualizationAlgorithmId)
      if (spec && spec.type === AlgorithmType.DSTAR_LITE && this.dStarLitePlanner && this.startPos && this.endPos) {
        this.applyDStarLitePendingUpdates(spec)
        return
      }
      this.clearVisualization()
    }
  }

  updateCell(row: number, col: number, type: NodeType): void {
    if (row >= 0 && row < this.mapData.rows && col >= 0 && col < this.mapData.cols) {
      const prevType = this.mapData.grid[row][col]
      if (prevType !== type) {
        if (this.visualizationMode !== VisualizationMode.NONE && this.visualizationAlgorithmId !== null) {
          const spec = this.getAlgorithmSpecById(this.visualizationAlgorithmId)
          if (spec && spec.type === AlgorithmType.DSTAR_LITE) {
            const wasWalkable = prevType !== NodeType.OBSTACLE
            const isWalkable = type !== NodeType.OBSTACLE
            if (wasWalkable !== isWalkable) {
              this.dStarLitePendingCells.push({ row, col })
            }
            if (type === NodeType.START && this.startPos) {
              this.dStarLitePendingStart = { row: this.startPos.row, col: this.startPos.col }
            }
            if (type === NodeType.END && this.endPos) {
              this.dStarLitePendingGoal = { row: this.endPos.row, col: this.endPos.col }
            }
          }
        }
        this.mapData.grid[row][col] = type
        this.markMapChanged()
      }
    }
  }

  private applyDStarLitePendingUpdates(spec: AlgorithmSpec): void {
    if (!this.dStarLitePlanner || !this.startPos || !this.endPos) {
      this.clearVisualization()
      return
    }

    if (this.dStarLitePendingGoal) {
      this.dStarLitePendingCells = []
      this.dStarLitePendingStart = null
      this.dStarLitePendingGoal = null
      this.restartVisualization()
      return
    }

    if (this.dStarLitePendingStart) {
      this.dStarLitePlanner.moveStart(this.dStarLitePendingStart)
      this.dStarLitePendingStart = null
    }

    for (let i = 0; i < this.dStarLitePendingCells.length; i++) {
      const p = this.dStarLitePendingCells[i]
      this.dStarLitePlanner.notifyCellChanged(p.row, p.col)
    }
    this.dStarLitePendingCells = []

    const exploredIds: number[] = []
    const heuristicType = spec.heuristicType ? spec.heuristicType : this.params.heuristicType
    const opts: PathfindingOptions = {
      allowDiagonal: this.params.allowDiagonal,
      heuristicType: heuristicType,
      heuristicWeight: this.params.heuristicWeight,
      onStep: (currentId: number, _openIds: number[]) => {
        exploredIds.push(currentId)
      }
    }

    const out = this.dStarLitePlanner.replan(opts)
    const res = out.result

    const prevSteps = this.searchSteps
    const nextSteps: GridPos[][] = []
    for (let i = 0; i < prevSteps.length; i++) {
      nextSteps.push(prevSteps[i])
    }
    for (let i = 0; i < res.explored.length; i++) {
      nextSteps.push([res.explored[i]])
    }

    const prevExplored = this.visualizationExploredIds
    const nextExplored: number[] = []
    for (let i = 0; i < prevExplored.length; i++) {
      nextExplored.push(prevExplored[i])
    }
    for (let i = 0; i < exploredIds.length; i++) {
      nextExplored.push(exploredIds[i])
    }

    const pathIds: number[] = []
    for (let i = 0; i < res.path.length; i++) {
      pathIds.push(res.path[i].row * this.mapData.cols + res.path[i].col)
    }

    this.visualizationExploredIds = nextExplored
    this.visualizationPathIds = pathIds
    this.visualizationFound = res.found
    this.searchSteps = nextSteps
    this.ensureVisualizationMasks()
    this.setVisualizationStep(this.currentStep)
    this.statusText = 'D* Lite 已重新规划'
  }

  selectCell(row: number, col: number): void {
    if (this.currentMapType !== MapType.GRID) {
      return
    }
    if (row < 0 || row >= this.mapData.rows || col < 0 || col >= this.mapData.cols) {
      return
    }
    this.selectedCell = { row, col }
    this.selectedCellMenuOpen = false
  }

  clearSelectedCell(): void {
    this.selectedCell = null
    this.selectedCellMenuOpen = false
  }

  openSelectedCellMenu(): void {
    if (this.selectedCell === null) {
      return
    }
    if (this.currentTool !== ToolType.SELECT) {
      return
    }
    this.selectedCellMenuOpen = true
  }

  closeSelectedCellMenu(): void {
    this.selectedCellMenuOpen = false
  }

  setCellAsStart(row: number, col: number): void {
    if (this.currentMapType !== MapType.GRID) {
      return
    }
    if (row < 0 || row >= this.mapData.rows || col < 0 || col >= this.mapData.cols) {
      return
    }
    if (this.endPos && this.endPos.row === row && this.endPos.col === col) {
      this.endPos = null
    }
    if (this.startPos) {
      if (!(this.startPos.row === row && this.startPos.col === col)) {
        this.updateCell(this.startPos.row, this.startPos.col, NodeType.EMPTY)
      }
    }
    this.startPos = { row, col }
    this.updateCell(row, col, NodeType.START)
    this.selectCell(row, col)
  }

  setCellAsEnd(row: number, col: number): void {
    if (this.currentMapType !== MapType.GRID) {
      return
    }
    if (row < 0 || row >= this.mapData.rows || col < 0 || col >= this.mapData.cols) {
      return
    }
    if (this.startPos && this.startPos.row === row && this.startPos.col === col) {
      this.startPos = null
    }
    if (this.endPos) {
      if (!(this.endPos.row === row && this.endPos.col === col)) {
        this.updateCell(this.endPos.row, this.endPos.col, NodeType.EMPTY)
      }
    }
    this.endPos = { row, col }
    this.updateCell(row, col, NodeType.END)
    this.selectCell(row, col)
  }

  setCellAsObstacle(row: number, col: number): void {
    if (this.currentMapType !== MapType.GRID) {
      return
    }
    if (row < 0 || row >= this.mapData.rows || col < 0 || col >= this.mapData.cols) {
      return
    }
    const cur = this.mapData.grid[row][col]
    const normalized = (cur === NodeType.PATH || cur === NodeType.EXPLORED) ? NodeType.EMPTY : cur
    if (normalized === NodeType.START) {
      this.startPos = null
    }
    if (normalized === NodeType.END) {
      this.endPos = null
    }
    this.updateCell(row, col, NodeType.OBSTACLE)
    this.selectCell(row, col)
  }

  applyToolAt(row: number, col: number): void {
    if (this.currentMapType === MapType.GRAPH) {
      this.applyGraphToolAt(row, col)
      return
    }
    if (this.currentMapType !== MapType.GRID) {
      return
    }
    if (this.currentTool === null || this.currentTool === ToolType.SELECT || this.currentTool === ToolType.RANDOM_OBSTACLE) {
      return
    }
    if (row < 0 || row >= this.mapData.rows || col < 0 || col >= this.mapData.cols) {
      return
    }

    const cur = this.mapData.grid[row][col]
    const normalized = (cur === NodeType.PATH || cur === NodeType.EXPLORED) ? NodeType.EMPTY : cur

    if (this.currentTool === ToolType.START) {
      if (this.endPos && this.endPos.row === row && this.endPos.col === col) {
        this.endPos = null
      }
      if (this.startPos) {
        if (!(this.startPos.row === row && this.startPos.col === col)) {
          this.updateCell(this.startPos.row, this.startPos.col, NodeType.EMPTY)
        }
      }
      this.startPos = { row, col }
      this.updateCell(row, col, NodeType.START)
      return
    }

    if (this.currentTool === ToolType.END) {
      if (this.startPos && this.startPos.row === row && this.startPos.col === col) {
        this.startPos = null
      }
      if (this.endPos) {
        if (!(this.endPos.row === row && this.endPos.col === col)) {
          this.updateCell(this.endPos.row, this.endPos.col, NodeType.EMPTY)
        }
      }
      this.endPos = { row, col }
      this.updateCell(row, col, NodeType.END)
      return
    }

    if (this.currentTool === ToolType.OBSTACLE) {
      if (normalized === NodeType.START) {
        this.startPos = null
      }
      if (normalized === NodeType.END) {
        this.endPos = null
      }
      this.updateCell(row, col, NodeType.OBSTACLE)
      return
    }

    if (this.currentTool === ToolType.ERASER) {
      if (normalized === NodeType.START) {
        this.startPos = null
      }
      if (normalized === NodeType.END) {
        this.endPos = null
      }
      this.updateCell(row, col, NodeType.EMPTY)
    }
  }

  updateMapData(data: MapData): void {
    this.mapData = data
    this.markMapChanged()
  }

  resetSearchState(): void {
    this.searchedNodes = 0
    this.pathLength = 0
    this.elapsedTime = 0
    this.statusText = '就绪'
    this.searchSteps = []
    this.currentStep = 0
  }

  updateSearchProgress(explored: number, path: number, time: number): void {
    this.searchedNodes = explored
    this.pathLength = path
    this.elapsedTime = time
  }

  setSearchSteps(steps: GridPos[][]): void {
    this.searchSteps = steps
    this.currentStep = 0
  }

  nextStep(): void {
    this.pauseVisualizationPlayback()
    this.setVisualizationStep(this.currentStep + 1)
  }

  prevStep(): void {
    this.pauseVisualizationPlayback()
    this.setVisualizationStep(this.currentStep - 1)
  }

  toggleVisualizationPlayback(): void {
    if (this.visualizationMode === VisualizationMode.NONE) {
      return
    }
    if (this.visualizationPlaying) {
      this.pauseVisualizationPlayback()
      return
    }
    this.startVisualizationPlayback()
  }

  startVisualizationPlayback(): void {
    if (this.visualizationMode === VisualizationMode.NONE) {
      return
    }
    if (this.searchSteps.length <= 1) {
      return
    }
    if (this.currentStep >= this.searchSteps.length - 1) {
      this.setVisualizationStep(0)
    }
    this.visualizationPlaying = true
    if (this.visualizationTimerId >= 0) {
      clearInterval(this.visualizationTimerId)
      this.visualizationTimerId = -1
    }
    const interval = this.params.animationSpeed > 10 ? this.params.animationSpeed : 10
    this.visualizationTimerId = setInterval(() => {
      if (!this.visualizationPlaying) {
        return
      }
      if (this.searchSteps.length === 0) {
        this.pauseVisualizationPlayback()
        return
      }
      if (this.currentStep >= this.searchSteps.length - 1) {
        this.pauseVisualizationPlayback()
        return
      }
      this.setVisualizationStep(this.currentStep + 1)
    }, interval)
  }

  pauseVisualizationPlayback(): void {
    if (this.visualizationTimerId >= 0) {
      clearInterval(this.visualizationTimerId)
      this.visualizationTimerId = -1
    }
    this.visualizationPlaying = false
  }

  clearVisualization(): void {
    this.pauseVisualizationPlayback()
    this.visualizationMode = VisualizationMode.NONE
    this.visualizationAlgorithmId = null
    this.searchSteps = []
    this.currentStep = 0
    this.visualizationClosedMask = []
    this.visualizationPathMask = []
    this.visualizationCurrentId = -1
    this.visualizationFound = false
    this.visualizationExploredIds = []
    this.visualizationPathIds = []
    this.dStarLitePlanner = null
    this.dStarLitePendingCells = []
    this.dStarLitePendingStart = null
    this.dStarLitePendingGoal = null
  }

  restartVisualization(): void {
    if (this.visualizationMode === VisualizationMode.NONE || this.visualizationAlgorithmId === null) {
      return
    }
    const keepPlaying = this.visualizationPlaying
    this.pauseVisualizationPlayback()
    const spec = this.getAlgorithmSpecById(this.visualizationAlgorithmId)
    if (!spec) {
      this.clearVisualization()
      return
    }
    this.startVisualization(this.visualizationMode, spec)
    if (keepPlaying) {
      this.startVisualizationPlayback()
    }
  }

  startVisualization(mode: VisualizationMode, spec: AlgorithmSpec): void {
    if (this.currentMapType === MapType.GRID) {
      if (!this.startPos || !this.endPos) {
        this.statusText = '请先设置起点与终点'
        return
      }
      if (!(spec.type === AlgorithmType.ASTAR
        || spec.type === AlgorithmType.DIJKSTRA
        || spec.type === AlgorithmType.DSTAR_LITE
        || spec.type === AlgorithmType.THETA_STAR
        || spec.type === AlgorithmType.RRT
        || spec.type === AlgorithmType.PRM
        || spec.type === AlgorithmType.BFS
        || spec.type === AlgorithmType.DFS
        || spec.type === AlgorithmType.GREEDY_BFS
        || spec.type === AlgorithmType.IDA_STAR)) {
        this.statusText = '当前仅实现 A* / Dijkstra / D* Lite / Theta* / RRT / PRM / BFS / DFS / 贪心BFS / IDA* 的可视化'
        return
      }
      const map = new GridMapFromMapData(this.mapData)
      const exploredIds: number[] = []
      const heuristicType = spec.type === AlgorithmType.ASTAR && spec.heuristicType ? spec.heuristicType : this.params.heuristicType
      const heuristicWeight = spec.type === AlgorithmType.IDA_STAR && spec.weight !== undefined ? spec.weight : (spec.type === AlgorithmType.DSTAR_LITE ? 1.0 : this.params.heuristicWeight)
      const opts: PathfindingOptions = {
        allowDiagonal: this.params.allowDiagonal,
        heuristicType: heuristicType,
        heuristicWeight: heuristicWeight,
        onStep: (currentId: number, _openIds: number[]) => {
          exploredIds.push(currentId)
        }
      }
      let res: PathfindingResult
      if (spec.type === AlgorithmType.ASTAR) {
        this.dStarLitePlanner = null
        res = new AStarPathfinder().findPath(map, this.startPos, this.endPos, opts)
      } else if (spec.type === AlgorithmType.DIJKSTRA) {
        this.dStarLitePlanner = null
        res = new DijkstraPathfinder().findPath(map, this.startPos, this.endPos, opts)
      } else if (spec.type === AlgorithmType.DSTAR_LITE) {
        this.dStarLitePendingCells = []
        this.dStarLitePendingStart = null
        this.dStarLitePendingGoal = null
        this.dStarLitePlanner = new DStarLitePlanner(map, this.startPos, this.endPos, opts)
        res = this.dStarLitePlanner.replan(opts).result
      } else if (spec.type === AlgorithmType.THETA_STAR) {
        this.dStarLitePlanner = null
        res = new ThetaStarPathfinder().findPath(map, this.startPos, this.endPos, opts)
      } else if (spec.type === AlgorithmType.RRT) {
        this.dStarLitePlanner = null
        res = new RRTPathfinder().findPath(map, this.startPos, this.endPos, opts)
      } else if (spec.type === AlgorithmType.PRM) {
        this.dStarLitePlanner = null
        res = new PRMPathfinder().findPath(map, this.startPos, this.endPos, opts)
      } else if (spec.type === AlgorithmType.BFS) {
        this.dStarLitePlanner = null
        res = new BFSPathfinder().findPath(map, this.startPos, this.endPos, opts)
      } else if (spec.type === AlgorithmType.DFS) {
        this.dStarLitePlanner = null
        res = new DFSPathfinder().findPath(map, this.startPos, this.endPos, opts)
      } else {
        this.dStarLitePlanner = null
        if (spec.type === AlgorithmType.GREEDY_BFS) {
          res = new GreedyBFSPathfinder().findPath(map, this.startPos, this.endPos, opts)
        } else {
          res = new IDAStarPathfinder().findPath(map, this.startPos, this.endPos, opts)
        }
      }
      const steps: GridPos[][] = []
      for (let i = 0; i < res.explored.length; i++) {
        steps.push([res.explored[i]])
      }
      if (exploredIds.length === 0) {
        for (let i = 0; i < res.explored.length; i++) {
          exploredIds.push(res.explored[i].row * this.mapData.cols + res.explored[i].col)
        }
      }
      const pathIds: number[] = []
      for (let i = 0; i < res.path.length; i++) {
        pathIds.push(res.path[i].row * this.mapData.cols + res.path[i].col)
      }
      this.visualizationMode = mode
      this.visualizationAlgorithmId = spec.id
      this.visualizationExploredIds = exploredIds
      this.visualizationPathIds = pathIds
      this.visualizationFound = res.found
      this.searchSteps = steps
      this.currentStep = 0
      this.ensureVisualizationMasks()
      this.setVisualizationStep(0)
      this.statusText = '可视化已生成'
      return
    }
    if (this.currentMapType === MapType.GRAPH) {
      if (this.graphStartNodeId <= 0 || this.graphEndNodeId <= 0) {
        this.statusText = '请先设置起点与终点'
        return
      }
      if (!(spec.type === AlgorithmType.ASTAR
        || spec.type === AlgorithmType.DIJKSTRA
        || spec.type === AlgorithmType.BFS
        || spec.type === AlgorithmType.DFS
        || spec.type === AlgorithmType.GREEDY_BFS)) {
        this.statusText = '当前仅实现 A* / Dijkstra / BFS / DFS / 贪心BFS 的可视化'
        return
      }
      const directed = this.params.graphEdgeDirection === 'directed'
      const exploredIds: number[] = []
      const heuristicType = spec.type === AlgorithmType.ASTAR && spec.heuristicType ? spec.heuristicType : this.params.heuristicType
      const opts: PathfindingOptions = {
        allowDiagonal: false,
        heuristicType: heuristicType,
        heuristicWeight: this.params.heuristicWeight,
        onStep: (currentId: number, _openIds: number[]) => {
          exploredIds.push(currentId)
        }
      }
      let res: GraphSearchResult
      this.dStarLitePlanner = null
      if (spec.type === AlgorithmType.ASTAR) {
        res = new GraphAStarPathfinder().findPath(this.graphNodes, this.graphEdges, this.graphStartNodeId, this.graphEndNodeId, opts, directed, heuristicType)
      } else if (spec.type === AlgorithmType.DIJKSTRA) {
        res = new GraphDijkstraPathfinder().findPath(this.graphNodes, this.graphEdges, this.graphStartNodeId, this.graphEndNodeId, opts, directed)
      } else if (spec.type === AlgorithmType.BFS) {
        res = new GraphBFSPathfinder().findPath(this.graphNodes, this.graphEdges, this.graphStartNodeId, this.graphEndNodeId, opts, directed)
      } else if (spec.type === AlgorithmType.DFS) {
        res = new GraphDFSPathfinder().findPath(this.graphNodes, this.graphEdges, this.graphStartNodeId, this.graphEndNodeId, opts, directed)
      } else {
        res = new GraphGreedyBFSPathfinder().findPath(this.graphNodes, this.graphEdges, this.graphStartNodeId, this.graphEndNodeId, opts, directed, heuristicType)
      }
      if (exploredIds.length === 0) {
        for (let i = 0; i < res.exploredIds.length; i++) {
          exploredIds.push(res.exploredIds[i])
        }
      }
      const steps: GridPos[][] = []
      for (let i = 0; i < exploredIds.length; i++) {
        const step: GridPos[] = []
        steps.push(step)
      }
      this.visualizationMode = mode
      this.visualizationAlgorithmId = spec.id
      this.visualizationExploredIds = exploredIds
      this.visualizationPathIds = res.pathIds
      this.visualizationFound = res.found
      this.searchSteps = steps
      this.currentStep = 0
      this.ensureVisualizationMasks()
      this.setVisualizationStep(0)
      this.statusText = '可视化已生成'
      return
    }
    this.statusText = '当前地图类型暂不支持可视化'
  }

  ensureVisualizationMasks(): void {
    const n = this.currentMapType === MapType.GRAPH ? Math.max(1, this.graphNextNodeId + 1) : this.mapData.rows * this.mapData.cols
    if (this.visualizationClosedMask.length !== n) {
      this.visualizationClosedMask = new Array<boolean>(n).fill(false)
    }
    if (this.visualizationPathMask.length !== n) {
      this.visualizationPathMask = new Array<boolean>(n).fill(false)
    }
    for (let i = 0; i < n; i++) {
      this.visualizationClosedMask[i] = false
      this.visualizationPathMask[i] = false
    }
    for (let i = 0; i < this.visualizationPathIds.length; i++) {
      const id = this.visualizationPathIds[i]
      if (id >= 0 && id < n) {
        this.visualizationPathMask[id] = true
      }
    }
  }

  setVisualizationStep(step: number): void {
    if (this.visualizationMode === VisualizationMode.NONE) {
      if (step < 0) {
        this.currentStep = 0
      } else {
        this.currentStep = step
      }
      return
    }
    const max = this.searchSteps.length > 0 ? this.searchSteps.length - 1 : 0
    const safe = step < 0 ? 0 : (step > max ? max : step)
    if (this.searchSteps.length === 0) {
      this.currentStep = 0
      return
    }

    const prev = this.currentStep
    this.currentStep = safe

    const n = this.currentMapType === MapType.GRAPH ? Math.max(1, this.graphNextNodeId + 1) : this.mapData.rows * this.mapData.cols
    if (this.visualizationClosedMask.length !== n) {
      this.ensureVisualizationMasks()
    }

    if (safe < prev) {
      for (let i = 0; i < n; i++) {
        this.visualizationClosedMask[i] = false
      }
      for (let i = 0; i <= safe && i < this.visualizationExploredIds.length; i++) {
        const id = this.visualizationExploredIds[i]
        if (id >= 0 && id < n) {
          this.visualizationClosedMask[id] = true
        }
      }
    } else {
      for (let i = prev + 1; i <= safe && i < this.visualizationExploredIds.length; i++) {
        const id = this.visualizationExploredIds[i]
        if (id >= 0 && id < n) {
          this.visualizationClosedMask[id] = true
        }
      }
    }

    this.visualizationCurrentId = safe < this.visualizationExploredIds.length ? this.visualizationExploredIds[safe] : -1
  }

  generateRandomObstacles(): void {
    const obstacleDensity = 0.25
    for (let i = 0; i < this.mapData.rows; i++) {
      for (let j = 0; j < this.mapData.cols; j++) {
        const cur = this.mapData.grid[i][j]
        if (cur === NodeType.START || cur === NodeType.END) {
          continue
        }
        this.mapData.grid[i][j] = Math.random() < obstacleDensity ? NodeType.OBSTACLE : NodeType.EMPTY
      }
    }
    this.markMapChanged()
  }

  private pickRandomEmptyCell(exclude: GridPos | null): GridPos | null {
    if (this.currentMapType !== MapType.GRID) {
      return null
    }
    const candidates: GridPos[] = []
    for (let i = 0; i < this.mapData.rows; i++) {
      for (let j = 0; j < this.mapData.cols; j++) {
        if (this.mapData.grid[i][j] === NodeType.OBSTACLE) {
          continue
        }
        if (exclude && exclude.row === i && exclude.col === j) {
          continue
        }
        candidates.push({ row: i, col: j })
      }
    }
    if (candidates.length === 0) {
      return null
    }
    return candidates[Math.floor(Math.random() * candidates.length)]
  }

  generateRandomStarting(): void {
    const exclude = this.endPos
    const p = this.pickRandomEmptyCell(exclude)
    if (!p) {
      this.statusText = '没有可用空地生成起点'
      return
    }
    this.setCellAsStart(p.row, p.col)
  }

  generateRandomFinishing(): void {
    const exclude = this.startPos
    const p = this.pickRandomEmptyCell(exclude)
    if (!p) {
      this.statusText = '没有可用空地生成终点'
      return
    }
    this.setCellAsEnd(p.row, p.col)
  }

  resizeMap(rows: number, cols: number): void {
    const safeRows = rows > 0 ? rows : 20
    const safeCols = cols > 0 ? cols : 20
    this.mapData = this.createEmptyMap(safeRows, safeCols)
    this.markMapChanged()
    this.updateParams({ gridRows: safeRows, gridCols: safeCols })
    this.statusText = `地图大小: ${safeCols}×${safeRows}`
  }

  generateEmptyMap(rows: number = this.mapData.rows, cols: number = this.mapData.cols): void {
    const safeRows = rows > 0 ? rows : 20
    const safeCols = cols > 0 ? cols : 20
    this.mapData = this.createEmptyMap(safeRows, safeCols)
    this.markMapChanged()
    this.updateParams({ gridRows: safeRows, gridCols: safeCols })
  }

  generateMazeMap(rows: number = this.mapData.rows, cols: number = this.mapData.cols): void {
    const safeRows = rows > 0 ? rows : 20
    const safeCols = cols > 0 ? cols : 20
    const grid: NodeType[][] = []
    for (let i = 0; i < safeRows; i++) {
      grid[i] = []
      for (let j = 0; j < safeCols; j++) {
        grid[i][j] = NodeType.OBSTACLE
      }
    }

    const carve = (x: number, y: number) => {
      grid[y][x] = NodeType.EMPTY
      const directions = [
        [0, -2], [0, 2], [-2, 0], [2, 0]
      ].sort(() => Math.random() - 0.5)

      for (let i = 0; i < directions.length; i++) {
        const dx = directions[i][0]
        const dy = directions[i][1]
        const nx = x + dx
        const ny = y + dy
        if (ny > 0 && ny < safeRows - 1 && nx > 0 && nx < safeCols - 1 && grid[ny][nx] === NodeType.OBSTACLE) {
          grid[y + dy / 2][x + dx / 2] = NodeType.EMPTY
          carve(nx, ny)
        }
      }
    }

    const startX = 1
    const startY = 1
    carve(startX, startY)
    this.mapData = { grid, rows: safeRows, cols: safeCols }
    this.markMapChanged()
    this.updateParams({ gridRows: safeRows, gridCols: safeCols })
  }

  generateRoomsMap(rows: number = this.mapData.rows, cols: number = this.mapData.cols): void {
    const safeRows = rows > 0 ? rows : 20
    const safeCols = cols > 0 ? cols : 20
    const grid: NodeType[][] = []
    for (let i = 0; i < safeRows; i++) {
      grid[i] = []
      for (let j = 0; j < safeCols; j++) {
        grid[i][j] = NodeType.EMPTY
      }
    }

    for (let i = 0; i < safeCols; i++) {
      grid[Math.floor(safeRows / 3)][i] = NodeType.OBSTACLE
      grid[Math.floor(safeRows * 2 / 3)][i] = NodeType.OBSTACLE
    }
    for (let i = 0; i < safeRows; i++) {
      grid[i][Math.floor(safeCols / 3)] = NodeType.OBSTACLE
      grid[i][Math.floor(safeCols * 2 / 3)] = NodeType.OBSTACLE
    }

    const doors = [
      [Math.floor(safeRows / 3), Math.floor(safeCols / 6)],
      [Math.floor(safeRows / 3), Math.floor(safeCols / 2)],
      [Math.floor(safeRows / 3), Math.floor(safeCols * 5 / 6)],
      [Math.floor(safeRows * 2 / 3), Math.floor(safeCols / 6)],
      [Math.floor(safeRows * 2 / 3), Math.floor(safeCols / 2)],
      [Math.floor(safeRows * 2 / 3), Math.floor(safeCols * 5 / 6)],
      [Math.floor(safeRows / 6), Math.floor(safeCols / 3)],
      [Math.floor(safeRows / 2), Math.floor(safeCols / 3)],
      [Math.floor(safeRows * 5 / 6), Math.floor(safeCols / 3)],
      [Math.floor(safeRows / 6), Math.floor(safeCols * 2 / 3)],
      [Math.floor(safeRows / 2), Math.floor(safeCols * 2 / 3)],
      [Math.floor(safeRows * 5 / 6), Math.floor(safeCols * 2 / 3)]
    ]

    for (let i = 0; i < doors.length; i++) {
      const r = doors[i][0]
      const c = doors[i][1]
      if (r >= 0 && r < safeRows && c >= 0 && c < safeCols) {
        grid[r][c] = NodeType.EMPTY
      }
    }

    this.mapData = { grid, rows: safeRows, cols: safeCols }
    this.markMapChanged()
    this.updateParams({ gridRows: safeRows, gridCols: safeCols })
  }

  generateSymmetricMap(rows: number = this.mapData.rows, cols: number = this.mapData.cols): void {
    const safeRows = rows > 0 ? rows : 20
    const safeCols = cols > 0 ? cols : 20
    const grid: NodeType[][] = []
    for (let i = 0; i < safeRows; i++) {
      grid[i] = []
      for (let j = 0; j < safeCols; j++) {
        grid[i][j] = NodeType.EMPTY
      }
    }

    const addObstacle = (r: number, c: number) => {
      if (r >= 0 && r < safeRows && c >= 0 && c < safeCols) {
        grid[r][c] = NodeType.OBSTACLE
        grid[r][safeCols - 1 - c] = NodeType.OBSTACLE
        grid[safeRows - 1 - r][c] = NodeType.OBSTACLE
        grid[safeRows - 1 - r][safeCols - 1 - c] = NodeType.OBSTACLE
      }
    }

    for (let i = 2; i < safeRows - 2; i += 3) {
      for (let j = 2; j < safeCols / 2 - 2; j += 4) {
        addObstacle(i, j)
      }
    }

    this.mapData = { grid, rows: safeRows, cols: safeCols }
    this.markMapChanged()
    this.updateParams({ gridRows: safeRows, gridCols: safeCols })
  }

  generateRandomMap(rows: number = this.mapData.rows, cols: number = this.mapData.cols): void {
    const safeRows = rows > 0 ? rows : 20
    const safeCols = cols > 0 ? cols : 20
    this.mapData = this.createEmptyMap(safeRows, safeCols)
    this.updateParams({ gridRows: safeRows, gridCols: safeCols })
    this.generateRandomObstacles()
  }

  generateGraphMap(rows: number = this.mapData.rows, cols: number = this.mapData.cols): void {
    const safeRows = rows > 0 ? rows : 20
    const safeCols = cols > 0 ? cols : 20
    this.mapData = this.createEmptyMap(safeRows, safeCols)
    this.updateParams({ gridRows: safeRows, gridCols: safeCols })
    this.graphVisualRows = safeRows
    this.graphVisualCols = safeCols
    this.graphNodes = []
    this.graphSelectedNodeId = -1
    this.graphNextNodeId = 1
    this.markMapChanged()
    this.statusText = '关系图已生成'
  }

  generate2D5Map(rows: number = this.mapData.rows, cols: number = this.mapData.cols): void {
    const safeRows = rows > 0 ? rows : 20
    const safeCols = cols > 0 ? cols : 20
    this.mapData = this.createEmptyMap(safeRows, safeCols)
    this.updateParams({ gridRows: safeRows, gridCols: safeCols })
    
    for (let i = 0; i < safeRows; i++) {
      for (let j = 0; j < safeCols; j++) {
        const height = Math.floor(Math.random() * 5)
        if (height > 3) {
          this.mapData.grid[i][j] = NodeType.OBSTACLE
        }
      }
    }
    this.markMapChanged()
  }

  generate3DMap(rows: number = this.mapData.rows, cols: number = this.mapData.cols): void {
    const safeRows = rows > 0 ? rows : 20
    const safeCols = cols > 0 ? cols : 20
    this.mapData = this.createEmptyMap(safeRows, safeCols)
    this.updateParams({ gridRows: safeRows, gridCols: safeCols })
    
    for (let i = 0; i < safeRows; i++) {
      for (let j = 0; j < safeCols; j++) {
        const noise = Math.sin(i * 0.3) * Math.cos(j * 0.3) * Math.random() * 0.5 + Math.random() * 0.5
        if (noise > 0.7) {
          this.mapData.grid[i][j] = NodeType.OBSTACLE
        }
      }
    }
    this.markMapChanged()
  }

  toggleTheme(): void {
    const newTheme = this.theme === 'light' ? 'dark' : 'light'
    this.theme = newTheme
    this.updateParams({ theme: newTheme })
  }

  getColor(colorName: string): string {
    const lightColors: Record<string, string> = {
      'navix_bg_primary': '#F5F5F5',
      'navix_bg_canvas': '#FFFFFF',
      'navix_bg_toolbar': '#F0F0F0',
      'navix_bg_panel': '#EBEBEB',
      'navix_text_primary': '#1A1A1A',
      'navix_text_secondary': '#666666',
      'navix_border_color': '#D0D0D0',
      'navix_icon_color': '#333333',
      'navix_grid_line': '#DDDDDD',
      'navix_accent_highlight': '#007AFF',
      'navix_node_start': '#4CAF50',
      'navix_node_end': '#F44336',
      'navix_node_obstacle': '#424242',
      'navix_node_explored': '#90CAF9',
      'navix_node_path': '#FFEB3B',
      'navix_graph_node_default': '#374151',
      'navix_graph_edge_default': '#6B7280',
      'navix_button_active': '#007AFF',
      'navix_button_inactive': '#BDBDBD'
    }
    
    const darkColors: Record<string, string> = {
      'navix_bg_primary': '#181818',
      'navix_bg_canvas': '#1A1A1A',
      'navix_bg_toolbar': '#222222',
      'navix_bg_panel': '#2A2A2A',
      'navix_text_primary': '#E0E0E0',
      'navix_text_secondary': '#999999',
      'navix_border_color': '#404040',
      'navix_icon_color': '#CCCCCC',
      'navix_grid_line': '#3A3A3A',
      'navix_accent_highlight': '#0A84FF',
      'navix_node_start': '#66BB6A',
      'navix_node_end': '#EF5350',
      'navix_node_obstacle': '#757575',
      'navix_node_explored': '#42A5F5',
      'navix_node_path': '#FFEE58',
      'navix_graph_node_default': '#D1D5DB',
      'navix_graph_edge_default': '#6B7280',
      'navix_button_active': '#0A84FF',
      'navix_button_inactive': '#616161'
    }
    
    const colors = this.theme === 'light' ? lightColors : darkColors
    return colors[colorName] || '#000000'
  }

  // ============================================================
  // 导出/导入
  // ============================================================

  getExportJson(): string {
    return MapIO.exportMap(
      this.currentMapType,
      this.params,
      this.mapData,
      this.startPos,
      this.endPos,
      this.graphNodes,
      this.graphEdges,
      this.graphVisualRows,
      this.graphVisualCols,
      this.graphNextNodeId,
      this.graphNextEdgeId,
      this.graphStartNodeId,
      this.graphEndNodeId
    )
  }

  importFromJson(jsonStr: string): boolean {
    const data = MapIO.parseImport(jsonStr)
    if (!data) {
      this.statusText = '导入失败：无效的 JSON 格式'
      return false
    }

    // 导入参数
    if (data.params) {
      this.updateParams(data.params)
    }

    if (data.mapType === 'grid') {
      if (!MapIO.validateGridData(data)) {
        this.statusText = '导入失败：栅格数据验证不通过'
        return false
      }
      const g = data.grid!
      const grid: NodeType[][] = []
      for (let i = 0; i < g.rows; i++) {
        grid[i] = []
        for (let j = 0; j < g.cols; j++) {
          const v = g.cells[i][j]
          grid[i][j] = v as NodeType
        }
      }
      this.mapData = { grid, rows: g.rows, cols: g.cols }
      this.startPos = g.startPos
      this.endPos = g.endPos
      this.currentMapType = MapType.GRID
      this.selectedCell = null
      this.selectedCellMenuOpen = false
      this.graphNodes = []
      this.graphEdges = []
      this.graphSelectedNodeId = -1
      this.graphStartNodeId = -1
      this.graphEndNodeId = -1
      this.graphNextNodeId = 1
      this.graphNextEdgeId = 1
      this.graphSelectedShowLabel = false
      this.graphEditMenuOpen = false
      this.graphEditDialogOpen = false
      this.graphEditTargetId = -1
      if (this.currentTool === ToolType.GRAPH_NODE || this.currentTool === ToolType.GRAPH_ERASER
        || this.currentTool === ToolType.GRAPH_GENERATE || this.currentTool === ToolType.GRAPH_EDIT
        || this.currentTool === ToolType.GRAPH_PATH) {
        this.currentTool = null
      }
      this.clearVisualization()
      this.compareResults = []
      this.compareVersion = this.compareVersion + 1
      this.markMapChanged()
      this.statusText = '栅格地图导入成功'
      return true
    }

    if (data.mapType === 'graph') {
      if (!MapIO.validateGraphData(data)) {
        this.statusText = '导入失败：关系图数据验证不通过'
        return false
      }
      const g = data.graph!
      this.graphVisualRows = g.visualRows
      this.graphVisualCols = g.visualCols
      this.graphNextNodeId = g.nextNodeId
      this.graphNextEdgeId = g.nextEdgeId
      this.graphStartNodeId = g.startNodeId
      this.graphEndNodeId = g.endNodeId
      this.graphNodes = g.nodes
      this.graphEdges = g.edges
      this.currentMapType = MapType.GRAPH
      this.startPos = null
      this.endPos = null
      this.selectedCell = null
      this.selectedCellMenuOpen = false
      this.graphSelectedNodeId = -1
      this.graphSelectedShowLabel = false
      this.graphEditMenuOpen = false
      this.graphEditDialogOpen = false
      this.graphEditTargetId = -1
      this.mapData = this.createEmptyMap(Math.max(g.visualRows, 20), Math.max(g.visualCols, 20))
      if (this.currentTool === ToolType.OBSTACLE || this.currentTool === ToolType.ERASER
        || this.currentTool === ToolType.RANDOM_OBSTACLE || this.currentTool === ToolType.RANDOM_STARTING
        || this.currentTool === ToolType.RANDOM_FINISHING) {
        this.currentTool = null
      }
      this.clearVisualization()
      this.compareResults = []
      this.compareVersion = this.compareVersion + 1
      this.markMapChanged()
      this.statusText = '关系图导入成功'
      return true
    }

    this.statusText = '导入失败：未知的地图类型'
    return false
  }
}

export const navixStore = new NavixStore()
