export interface AnimationSpeedPreset {
  id: string
  label: string
  shortLabel: string
  speedMs: number
}

export const animationSpeedPresets: AnimationSpeedPreset[] = [
  { id: '0.5x', label: '0.5×（慢）', shortLabel: '0.5×', speedMs: 100 },
  { id: '1x', label: '1×（标准）', shortLabel: '1×', speedMs: 50 },
  { id: '2x', label: '2×（快）', shortLabel: '2×', speedMs: 25 },
  { id: '4x', label: '4×（很快）', shortLabel: '4×', speedMs: 12 }
]
