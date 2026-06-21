import {
  GridPos,
  GraphNode,
  GraphEdge,
  NodeType,
  MapData,
  MapType,
  NavixParams
} from '../models/MapTypes'

// ============================================================
// JSON 导出/导入数据结构定义
// ============================================================

export interface MapExportGridData {
  rows: number
  cols: number
  cells: number[][]
  startPos: GridPos | null
  endPos: GridPos | null
}

export interface MapExportGraphData {
  visualRows: number
  visualCols: number
  nextNodeId: number
  nextEdgeId: number
  startNodeId: number
  endNodeId: number
  nodes: GraphNode[]
  edges: GraphEdge[]
}

export interface MapExportData {
  version: string
  type: string
  timestamp: string
  mapType: string
  params: NavixParams
  grid?: MapExportGridData
  graph?: MapExportGraphData
}

// ============================================================
// 导出/导入实现
// ============================================================

export class MapIO {
  static readonly VERSION = '1.0'
  static readonly TYPE = 'navix_map'

  /**
   * 将当前地图状态序列化为 JSON 字符串
   */
  static exportMap(
    mapType: MapType,
    params: NavixParams,
    gridData: MapData | null,
    startPos: GridPos | null,
    endPos: GridPos | null,
    graphNodes: GraphNode[],
    graphEdges: GraphEdge[],
    graphVisualRows: number,
    graphVisualCols: number,
    graphNextNodeId: number,
    graphNextEdgeId: number,
    graphStartNodeId: number,
    graphEndNodeId: number
  ): string {
    const exportData: MapExportData = {
      version: MapIO.VERSION,
      type: MapIO.TYPE,
      timestamp: new Date().toISOString(),
      mapType: mapType === MapType.GRID ? 'grid' : (mapType === MapType.GRAPH ? 'graph' : 'unknown'),
      params: params
    }

    if (mapType === MapType.GRID && gridData) {
      const cells: number[][] = []
      for (let i = 0; i < gridData.rows; i++) {
        const row: number[] = []
        for (let j = 0; j < gridData.cols; j++) {
          row.push(gridData.grid[i][j])
        }
        cells.push(row)
      }
      exportData.grid = {
        rows: gridData.rows,
        cols: gridData.cols,
        cells: cells,
        startPos: startPos,
        endPos: endPos
      }
    }

    if (mapType === MapType.GRAPH) {
      exportData.graph = {
        visualRows: graphVisualRows,
        visualCols: graphVisualCols,
        nextNodeId: graphNextNodeId,
        nextEdgeId: graphNextEdgeId,
        startNodeId: graphStartNodeId,
        endNodeId: graphEndNodeId,
        nodes: graphNodes,
        edges: graphEdges
      }
    }

    return JSON.stringify(exportData, null, 2)
  }

  /**
   * 从 JSON 字符串解析地图数据
   */
  static parseImport(jsonStr: string): MapExportData | null {
    try {
      const data: MapExportData = JSON.parse(jsonStr) as MapExportData
      if (data.type !== MapIO.TYPE) {
        return null
      }
      if (data.mapType !== 'grid' && data.mapType !== 'graph') {
        return null
      }
      return data
    } catch (_e) {
      return null
    }
  }

  /**
   * 验证导入的栅格数据
   */
  static validateGridData(data: MapExportData): boolean {
    if (!data.grid) {
      return false
    }
    const g = data.grid
    if (g.rows <= 0 || g.cols <= 0) {
      return false
    }
    if (g.cells.length !== g.rows) {
      return false
    }
    for (let i = 0; i < g.rows; i++) {
      if (g.cells[i].length !== g.cols) {
        return false
      }
      for (let j = 0; j < g.cols; j++) {
        const v = g.cells[i][j]
        if (!Number.isFinite(v) || v < 0 || v > 5) {
          return false
        }
      }
    }
    return true
  }

  /**
   * 验证导入的关系图数据
   */
  static validateGraphData(data: MapExportData): boolean {
    if (!data.graph) {
      return false
    }
    const g = data.graph
    if (g.visualRows <= 0 || g.visualCols <= 0) {
      return false
    }
    if (!Array.isArray(g.nodes) || !Array.isArray(g.edges)) {
      return false
    }
    // 验证节点
    const nodeIds = new Set<number>()
    for (let i = 0; i < g.nodes.length; i++) {
      const n = g.nodes[i]
      if (!Number.isFinite(n.id) || n.id <= 0) {
        return false
      }
      if (nodeIds.has(n.id)) {
        return false
      }
      nodeIds.add(n.id)
      if (n.position.row < 0 || n.position.col < 0) {
        return false
      }
    }
    // 验证边
    for (let i = 0; i < g.edges.length; i++) {
      const e = g.edges[i]
      if (!Number.isFinite(e.id) || e.id <= 0) {
        return false
      }
      if (!nodeIds.has(e.sourceId) || !nodeIds.has(e.targetId)) {
        return false
      }
      if (e.sourceId === e.targetId) {
        return false
      }
    }
    return true
  }
}