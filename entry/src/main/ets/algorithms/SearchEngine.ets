import { HeapNode, MinHeap } from './MinHeap'

export interface SearchNeighbor {
  id: number
  cost: number
}

export interface SearchProblem {
  neighbors(id: number): SearchNeighbor[]
  heuristic(id: number, goalId: number): number
}

export interface SearchOptions {
  heuristicWeight: number
  onStep?: (currentId: number, openIds: number[]) => void
}

export interface SearchResult {
  found: boolean
  cost: number
  exploredIds: number[]
  pathIds: number[]
}

function reconstructPath(cameFrom: Map<number, number>, startId: number, goalId: number): number[] {
  const res: number[] = []
  if (startId === goalId) {
    res.push(startId)
    return res
  }
  let cur = goalId
  if (!cameFrom.has(cur)) {
    return res
  }
  res.push(cur)
  while (cur !== startId) {
    const prev = cameFrom.get(cur)
    if (prev === undefined) {
      return []
    }
    cur = prev
    res.push(cur)
  }
  res.reverse()
  return res
}

function computeCameFromCost(cameFrom: Map<number, number>, edgeCostFromParent: Map<number, number>, startId: number, goalId: number): number {
  if (startId === goalId) {
    return 0
  }
  let cur = goalId
  if (!cameFrom.has(cur)) {
    return 0
  }
  let cost = 0
  while (cur !== startId) {
    const c = edgeCostFromParent.get(cur)
    if (c !== undefined) {
      cost += c
    }
    const prev = cameFrom.get(cur)
    if (prev === undefined) {
      return 0
    }
    cur = prev
  }
  return cost
}

export function aStarSearch(problem: SearchProblem, startId: number, goalId: number, opts: SearchOptions): SearchResult {
  const explored: number[] = []
  const cameFrom: Map<number, number> = new Map<number, number>()
  const gScore: Map<number, number> = new Map<number, number>()
  const closed: Set<number> = new Set<number>()
  const open = new MinHeap()

  const w = Number.isFinite(opts.heuristicWeight) ? opts.heuristicWeight : 1.0
  gScore.set(startId, 0)
  open.push(new HeapNode(startId, problem.heuristic(startId, goalId) * w))

  while (open.size() > 0) {
    const node = open.pop()
    if (!node) {
      break
    }
    const cur = node.id
    if (closed.has(cur)) {
      continue
    }
    closed.add(cur)
    explored.push(cur)
    if (opts.onStep) {
      opts.onStep(cur, open.ids())
    }
    if (cur === goalId) {
      const cost = gScore.get(goalId) !== undefined ? gScore.get(goalId)! : 0
      return { found: true, cost: cost, exploredIds: explored, pathIds: reconstructPath(cameFrom, startId, goalId) }
    }

    const curG = gScore.get(cur) !== undefined ? gScore.get(cur)! : Number.POSITIVE_INFINITY
    const nbs = problem.neighbors(cur)
    for (let i = 0; i < nbs.length; i++) {
      const nb = nbs[i]
      if (closed.has(nb.id)) {
        continue
      }
      const tentative = curG + nb.cost
      const prevG = gScore.get(nb.id)
      if (prevG === undefined || tentative < prevG) {
        cameFrom.set(nb.id, cur)
        gScore.set(nb.id, tentative)
        const f = tentative + problem.heuristic(nb.id, goalId) * w
        open.push(new HeapNode(nb.id, f))
      }
    }
  }
  return { found: false, cost: 0, exploredIds: explored, pathIds: [] }
}

export function dijkstraSearch(problem: SearchProblem, startId: number, goalId: number, opts: SearchOptions): SearchResult {
  const safe: SearchOptions = { heuristicWeight: 0, onStep: opts.onStep }
  return aStarSearch(problem, startId, goalId, safe)
}

export function greedyBestFirstSearch(problem: SearchProblem, startId: number, goalId: number, opts: SearchOptions): SearchResult {
  const explored: number[] = []
  const cameFrom: Map<number, number> = new Map<number, number>()
  const edgeCostFromParent: Map<number, number> = new Map<number, number>()
  const visited: Set<number> = new Set<number>()
  const open = new MinHeap()

  visited.add(startId)
  open.push(new HeapNode(startId, problem.heuristic(startId, goalId)))

  while (open.size() > 0) {
    const node = open.pop()
    if (!node) {
      break
    }
    const cur = node.id
    explored.push(cur)
    if (opts.onStep) {
      opts.onStep(cur, open.ids())
    }
    if (cur === goalId) {
      return { found: true, cost: computeCameFromCost(cameFrom, edgeCostFromParent, startId, goalId), exploredIds: explored, pathIds: reconstructPath(cameFrom, startId, goalId) }
    }
    const nbs = problem.neighbors(cur)
    for (let i = 0; i < nbs.length; i++) {
      const nb = nbs[i]
      if (visited.has(nb.id)) {
        continue
      }
      visited.add(nb.id)
      cameFrom.set(nb.id, cur)
      edgeCostFromParent.set(nb.id, nb.cost)
      open.push(new HeapNode(nb.id, problem.heuristic(nb.id, goalId)))
    }
  }
  return { found: false, cost: 0, exploredIds: explored, pathIds: [] }
}

export function bfsSearch(problem: SearchProblem, startId: number, goalId: number, opts: SearchOptions): SearchResult {
  const explored: number[] = []
  const cameFrom: Map<number, number> = new Map<number, number>()
  const edgeCostFromParent: Map<number, number> = new Map<number, number>()
  const visited: Set<number> = new Set<number>()
  const q: number[] = []
  visited.add(startId)
  q.push(startId)

  while (q.length > 0) {
    const cur = q.shift()!
    explored.push(cur)
    if (opts.onStep) {
      opts.onStep(cur, q)
    }
    if (cur === goalId) {
      return { found: true, cost: computeCameFromCost(cameFrom, edgeCostFromParent, startId, goalId), exploredIds: explored, pathIds: reconstructPath(cameFrom, startId, goalId) }
    }
    const nbs = problem.neighbors(cur)
    for (let i = 0; i < nbs.length; i++) {
      const nb = nbs[i]
      if (visited.has(nb.id)) {
        continue
      }
      visited.add(nb.id)
      cameFrom.set(nb.id, cur)
      edgeCostFromParent.set(nb.id, nb.cost)
      q.push(nb.id)
    }
  }
  return { found: false, cost: 0, exploredIds: explored, pathIds: [] }
}

export function dfsSearch(problem: SearchProblem, startId: number, goalId: number, opts: SearchOptions): SearchResult {
  const explored: number[] = []
  const cameFrom: Map<number, number> = new Map<number, number>()
  const edgeCostFromParent: Map<number, number> = new Map<number, number>()
  const visited: Set<number> = new Set<number>()
  const st: number[] = []
  visited.add(startId)
  st.push(startId)

  while (st.length > 0) {
    const cur = st.pop()!
    explored.push(cur)
    if (opts.onStep) {
      opts.onStep(cur, st)
    }
    if (cur === goalId) {
      return { found: true, cost: computeCameFromCost(cameFrom, edgeCostFromParent, startId, goalId), exploredIds: explored, pathIds: reconstructPath(cameFrom, startId, goalId) }
    }
    const nbs = problem.neighbors(cur)
    for (let i = nbs.length - 1; i >= 0; i--) {
      const nb = nbs[i]
      if (visited.has(nb.id)) {
        continue
      }
      visited.add(nb.id)
      cameFrom.set(nb.id, cur)
      edgeCostFromParent.set(nb.id, nb.cost)
      st.push(nb.id)
    }
  }
  return { found: false, cost: 0, exploredIds: explored, pathIds: [] }
}
