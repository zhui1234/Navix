import { GraphEdge, GraphNode, HeuristicType } from '../models/MapTypes'
import { PathfindingOptions } from './PathfindingTypes'
import { SearchNeighbor, SearchOptions, SearchProblem, SearchResult, aStarSearch, bfsSearch, dfsSearch, dijkstraSearch, greedyBestFirstSearch } from './SearchEngine'

export interface GraphSearchResult {
  found: boolean
  cost: number
  exploredIds: number[]
  pathIds: number[]
}

class GraphSearchProblem implements SearchProblem {
  private nodeById: Map<number, GraphNode>
  private adj: Map<number, SearchNeighbor[]>
  private heuristicType: HeuristicType

  constructor(nodes: GraphNode[], edges: GraphEdge[], directed: boolean, heuristicType: HeuristicType) {
    this.nodeById = new Map<number, GraphNode>()
    for (let i = 0; i < nodes.length; i++) {
      this.nodeById.set(nodes[i].id, nodes[i])
    }
    this.adj = new Map<number, SearchNeighbor[]>()
    for (let i = 0; i < edges.length; i++) {
      const e = edges[i]
      this.pushEdge(e.sourceId, e.targetId, e.weight)
      if (!directed) {
        this.pushEdge(e.targetId, e.sourceId, e.weight)
      }
    }
    this.heuristicType = heuristicType
  }

  private pushEdge(srcId: number, dstId: number, weight: number): void {
    const safeW = Number.isFinite(weight) && weight > 0 ? weight : 1
    let list = this.adj.get(srcId)
    if (!list) {
      list = []
      this.adj.set(srcId, list)
    }
    const nb: SearchNeighbor = { id: dstId, cost: safeW }
    list.push(nb)
  }

  neighbors(id: number): SearchNeighbor[] {
    const list = this.adj.get(id)
    return list ? list : []
  }

  heuristic(id: number, goalId: number): number {
    const a = this.nodeById.get(id)
    const b = this.nodeById.get(goalId)
    if (!a || !b) {
      return 0
    }
    const dr = Math.abs(a.position.row - b.position.row)
    const dc = Math.abs(a.position.col - b.position.col)
    if (this.heuristicType === 'manhattan') {
      return dr + dc
    }
    if (this.heuristicType === 'chebyshev') {
      return Math.max(dr, dc)
    }
    if (this.heuristicType === 'octile') {
      const mn = Math.min(dr, dc)
      const mx = Math.max(dr, dc)
      return mx + (Math.SQRT2 - 1.0) * mn
    }
    return Math.sqrt(dr * dr + dc * dc)
  }
}

function toSearchOptions(opts: PathfindingOptions): SearchOptions {
  const w = Number.isFinite(opts.heuristicWeight) ? opts.heuristicWeight : 1.0
  return { heuristicWeight: w, onStep: opts.onStep }
}

function toGraphSearchResult(res: SearchResult): GraphSearchResult {
  return { found: res.found, cost: res.cost, exploredIds: res.exploredIds, pathIds: res.pathIds }
}

export class GraphAStarPathfinder {
  findPath(nodes: GraphNode[], edges: GraphEdge[], startId: number, goalId: number, opts: PathfindingOptions, directed: boolean, heuristicType: HeuristicType): GraphSearchResult {
    const problem = new GraphSearchProblem(nodes, edges, directed, heuristicType)
    return toGraphSearchResult(aStarSearch(problem, startId, goalId, toSearchOptions(opts)))
  }
}

export class GraphDijkstraPathfinder {
  findPath(nodes: GraphNode[], edges: GraphEdge[], startId: number, goalId: number, opts: PathfindingOptions, directed: boolean): GraphSearchResult {
    const problem = new GraphSearchProblem(nodes, edges, directed, 'manhattan')
    return toGraphSearchResult(dijkstraSearch(problem, startId, goalId, toSearchOptions(opts)))
  }
}

export class GraphBFSPathfinder {
  findPath(nodes: GraphNode[], edges: GraphEdge[], startId: number, goalId: number, opts: PathfindingOptions, directed: boolean): GraphSearchResult {
    const problem = new GraphSearchProblem(nodes, edges, directed, 'manhattan')
    return toGraphSearchResult(bfsSearch(problem, startId, goalId, toSearchOptions(opts)))
  }
}

export class GraphDFSPathfinder {
  findPath(nodes: GraphNode[], edges: GraphEdge[], startId: number, goalId: number, opts: PathfindingOptions, directed: boolean): GraphSearchResult {
    const problem = new GraphSearchProblem(nodes, edges, directed, 'manhattan')
    return toGraphSearchResult(dfsSearch(problem, startId, goalId, toSearchOptions(opts)))
  }
}

export class GraphGreedyBFSPathfinder {
  findPath(nodes: GraphNode[], edges: GraphEdge[], startId: number, goalId: number, opts: PathfindingOptions, directed: boolean, heuristicType: HeuristicType): GraphSearchResult {
    const problem = new GraphSearchProblem(nodes, edges, directed, heuristicType)
    return toGraphSearchResult(greedyBestFirstSearch(problem, startId, goalId, toSearchOptions(opts)))
  }
}

