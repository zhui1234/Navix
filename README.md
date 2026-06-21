<div align="center">

<!-- 项目 Logo / 图标占位 -->
<!-- ![Navix Logo](docs/images/logo.png) -->

# Navix

**HarmonyOS 空间算法可视化实验平台**

<!-- 项目主界面截图占位 -->
<!-- ![Navix 主界面](docs/images/main-ui.png) -->

[![HarmonyOS](https://img.shields.io/badge/HarmonyOS-ArkTS-blue)](https://developer.harmonyos.com/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

</div>

---

## 目录

- [项目简介](#项目简介)
- [核心特性](#核心特性)
- [功能展示](#功能展示)
- [支持的算法](#支持的算法)
- [技术架构](#技术架构)
- [快速开始](#快速开始)
- [使用指南](#使用指南)
- [项目结构](#项目结构)
- [路线图](#路线图)
- [贡献指南](#贡献指南)
- [许可证](#许可证)

---

## 项目简介

**Navix** 是一款专为 HarmonyOS 打造的路径规划与空间算法可视化实验平台。它集成了 **10+ 种经典与前沿路径规划算法**，支持栅格地图与关系图两种模式，提供实时动画回放、多算法对比、热力图可视化等丰富的交互功能。

无论你是算法学习者、研究者，还是开发者，Navix 都能帮助你：

- **直观理解** 不同搜索算法的执行过程与差异
- **实时对比** 多种算法在同一地图场景下的表现
- **深度探索** 启发函数、参数调节对搜索效率的影响
- **自定义实验** 自由编辑地图、调整参数、导出场景

---

## 核心特性

### 算法覆盖全面

从基础的 BFS/DFS，到经典的 A* 家族，再到高级的 D* Lite（动态重规划）、Theta*（任意角度路径规划）、RRT/PRM（基于采样的运动规划），Navix 几乎覆盖了路径规划领域的所有主流范式。

### 多算法实时对比

支持同时选择 **1~3 个算法** 进行对比运行，各算法的搜索路径以不同颜色叠加显示，直观对比搜索范围、路径质量与执行效率。

### 时间轴动画回放

内置 Timeline 时间轴系统，支持对算法执行过程进行 **播放/暂停、单步前进/后退、跳转首尾**，让你逐帧观察算法的 OPEN/CLOSED 集合变化。

### 双模式地图编辑

- **栅格模式**：自由绘制起点、终点、障碍物，支持随机生成、橡皮擦除
- **关系图模式**：添加/删除节点与边，支持拖拽布局、矩阵批量生成

### 丰富的可视化效果

- 算法搜索过程动画（OPEN/CLOSED 集合高亮）
- 多算法路径对比叠加显示
- 热力图可视化（搜索热度、路径密度、障碍分布）
- 4 档动画速度调节（0.5x ~ 4x）

### 数据导入导出

支持场景 JSON 格式的导入与导出，方便保存实验场景、分享测试用例。

### 深色/浅色主题

一键切换深色与浅色主题，适配不同使用环境。

---

## 功能展示

<!-- 功能截图占位区，建议尺寸：宽 800px 以上 -->

### 主界面布局

<!-- ![主界面](docs/images/screenshot-main.png) -->

> 经典的三栏布局：顶部标题栏、中央画布、底部状态栏，左右侧边栏可折叠收起。

### 栅格地图编辑

<!-- ![栅格编辑](docs/images/screenshot-grid-edit.png) -->

> 自由绘制起点、终点与障碍物，实时预览算法运行结果。

### 关系图模式

<!-- ![关系图](docs/images/screenshot-graph.png) -->

> 支持节点/边的增删改，自动生成邻接矩阵，适配图搜索算法。

### 多算法对比

<!-- ![算法对比](docs/images/screenshot-compare.png) -->

> 同时运行多个算法，直观对比搜索范围与路径差异。

### 时间轴回放

<!-- ![时间轴](docs/images/screenshot-timeline.png) -->

> 逐帧回放算法执行过程，观察每一步的决策逻辑。

### 热力图可视化

<!-- ![热力图](docs/images/screenshot-heatmap.png) -->

> 以热力图形式展示搜索热度、路径密度等空间分布信息。

### 设置中心

<!-- ![设置](docs/images/screenshot-settings.png) -->

> 丰富的地图与算法参数设置，满足各类实验需求。

---

## 支持的算法

### 经典网格图搜索

| 算法 | 特点 | 最优性 | 时间复杂度 |
|------|------|--------|-----------|
| **A\*** | 支持 4 种启发函数（Manhattan / Euclidean / Chebyshev / Octile），启发式权重可调 | 是* | O(b^d) |
| **Dijkstra** | 经典最短路径，无启发式引导 | 是 | O((V+E) log V) |
| **BFS** | 广度优先，按层扩展 | 是（无权图） | O(V+E) |
| **DFS** | 深度优先，栈实现 | 否 | O(V+E) |
| **Greedy BFS** | 仅使用启发函数，速度优先 | 否 | O(b^d) |
| **IDA\*** | 迭代加深，内存占用极低 O(d) | 是 | O(b^d) |

\* 当启发式可采纳时

### 增量式/动态规划

| 算法 | 特点 | 适用场景 |
|------|------|----------|
| **D\* Lite** | 增量式重规划，环境变化时仅需局部重新计算 | 动态环境、机器人导航 |

### 任意角度路径规划

| 算法 | 特点 | 适用场景 |
|------|------|----------|
| **Theta\*** | 视线检测生成平滑直线路径，突破网格约束 | 需要平滑路径的场景 |

### 基于采样的运动规划

| 算法 | 特点 | 适用场景 |
|------|------|----------|
| **RRT** | 快速随机树，goalBias 偏向目标采样 | 高维/连续空间 |
| **PRM** | 概率路线图，两阶段构建 + 图搜索 | 多查询场景 |

### 通用图搜索

| 算法 | 特点 |
|------|------|
| **Graph A\*** / **Graph BFS** / **Graph DFS** / **Graph Dijkstra** / **Graph Greedy BFS** | 面向通用图结构的搜索实现 |

---

## 技术架构

### 技术栈

- **开发语言**：ArkTS（HarmonyOS 原生开发语言）
- **UI 框架**：ArkUI（声明式 UI，@ComponentV2 / @ObservedV2）
- **构建工具**：Hvigor
- **目标平台**：HarmonyOS（手机、平板、2in1、车机、穿戴设备）

### 架构层次

```
┌─────────────────────────────────────────┐
│              UI 层 (ArkUI)               │
│  TitleBar / MainCanvas / StatusBar       │
│  LeftPanel / RightPanel / Dialogs        │
├─────────────────────────────────────────┤
│           状态管理层 (NavixStore)         │
│  @ObservedV2 + @Trace 响应式状态管理      │
├─────────────────────────────────────────┤
│           组件层 (Components)             │
│  工具面板 / 算法面板 / 地图设置 / 可视化    │
├─────────────────────────────────────────┤
│           算法层 (Algorithms)             │
│  A* / Dijkstra / BFS / DFS / ...         │
│  D* Lite / Theta* / RRT / PRM            │
├─────────────────────────────────────────┤
│           模型层 (Models)                 │
│  MapTypes / AnimationPresets             │
├─────────────────────────────────────────┤
│           渲染层 (Canvas)                 │
│  栅格渲染 / 关系图渲染 / 动画渲染           │
└─────────────────────────────────────────┘
```

### 设计亮点

- **统一抽象接口**：所有算法共享 `PathfindingOptions` 和 `PathfindingResult` 接口，支持统一的步进回调 `onStep`，便于可视化演示
- **双层架构**：既有面向网格的专用实现（性能优化），也有面向通用图的抽象引擎（灵活性）
- **完善的工程细节**：对角线移动拐角切割检测、D* Lite 完整 Key 比较逻辑、Theta* 精确视线检测与光栅化插值

---

## 快速开始

### 环境要求

- [DevEco Studio](https://developer.harmonyos.com/cn/develop/deveco-studio) 4.0 或更高版本
- HarmonyOS SDK API 9+
- Node.js 16+

### 克隆项目

```bash
git clone https://github.com/yourusername/navix.git
cd navix
```

### 安装依赖

```bash
npm install
# 或
ohpm install
```

### 运行项目

1. 使用 DevEco Studio 打开项目
2. 连接 HarmonyOS 设备或启动模拟器
3. 点击 **Run** 按钮（或按 `Shift + F10`）

---

## 使用指南

### 基本操作流程

1. **选择地图类型**：在右侧面板切换栅格图或关系图模式
2. **编辑地图**：使用左侧工具栏放置起点、终点和障碍物
3. **选择算法**：在左侧面板选择 1~3 个要对比的算法
4. **运行对比**：按 `Space` 键或点击播放按钮运行算法
5. **观察结果**：查看路径、搜索节点数、耗时等统计信息
6. **回放动画**：使用时间轴控制条回放算法执行过程

### 键盘快捷键

| 快捷键 | 功能 |
|--------|------|
| `Space` | 运行对比 / 播放暂停动画 |
| `+` | 放大画布 |
| `-` | 缩小画布 |
| `1` ~ `0` | 快速切换 10 种算法 |

### 地图编辑技巧

- **栅格模式**：点击或拖拽即可绘制，按住橡皮工具可擦除
- **关系图模式**：拖拽空白处添加节点，拖拽节点间连线创建边
- **随机生成**：使用工具栏的随机生成按钮快速创建测试场景

### 数据导入导出

- 点击标题栏菜单 → **文件** → **导出场景**，可将当前地图保存为 JSON 文件
- 点击 **导入场景**，可从 JSON 文件或剪贴板恢复地图

---

## 项目结构

```
Navix/
├── AppScope/                          # 应用级配置
│   ├── app.json5                      # 应用配置
│   └── resources/                     # 应用级资源
├── entry/                             # 入口模块
│   └── src/main/ets/
│       ├── algorithms/                # 算法实现
│       │   ├── AStar.ets
│       │   ├── BFS.ets
│       │   ├── DFS.ets
│       │   ├── Dijkstra.ets
│       │   ├── GreedyBFS.ets
│       │   ├── IDAStar.ets
│       │   ├── DStarLite.ets
│       │   ├── ThetaStar.ets
│       │   ├── RRT.ets
│       │   ├── PRM.ets
│       │   ├── SearchEngine.ets       # 通用图搜索引擎
│       │   ├── GraphSearch.ets        # 图结构包装器
│       │   ├── MinHeap.ets            # 最小堆实现
│       │   └── PathfindingTypes.ets   # 统一接口定义
│       ├── components/                # UI 组件
│       │   ├── TitleBar.ets
│       │   ├── StatusBar.ets
│       │   ├── MainCanvas.ets         # 核心画布
│       │   ├── LeftPanel.ets
│       │   ├── RightPanel.ets
│       │   ├── ToolsPanel.ets         # 工具面板
│       │   ├── AlgorithmsPanel.ets    # 算法面板
│       │   ├── MapSettingsPanel.ets   # 地图设置
│       │   ├── VisualizationPanel.ets # 可视化面板
│       │   ├── HeatmapPanel.ets       # 热力图面板
│       │   └── ...                    # 其他组件
│       ├── models/                    # 数据模型
│       │   ├── MapTypes.ets           # 地图类型定义
│       │   └── AnimationPresets.ets   # 动画预设
│       ├── store/
│       │   └── NavixStore.ets         # 全局状态管理
│       ├── pages/
│       │   └── Index.ets              # 入口页面
│       └── entryability/
│           └── EntryAbility.ets       # 应用入口 Ability
├── docs/                              # 文档
│   ├── design-notes.md
│   └── ui-design-notes.md
├── build-profile.json5                # 构建配置
└── README.md
```

---

## 路线图

- [x] 栅格地图核心实现
- [x] UI 层 + Canvas 渲染层
- [x] 自定义栅格地图编辑功能
- [x] A* 算法实现 + OPEN/CLOSED 可视化
- [x] Timeline 时间轴系统（回放/单步调试）
- [x] 多算法对比 + 参数调节 + 性能统计
- [x] 关系图模式 + 图搜索算法
- [x] 热力图系统框架
- [ ] 热力图完整功能实现
- [ ] 2.5D 地图渲染
- [ ] 3D 地图渲染
- [ ] AI 地图生成
- [ ] 更多高级算法（JPS、LPA*、Any-angle 等）

---

## 贡献指南

欢迎提交 Issue 和 Pull Request！

1. Fork 本仓库
2. 创建你的特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交你的更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 打开一个 Pull Request

---

## 许可证

本项目基于 [MIT](LICENSE) 许可证开源。

---

<div align="center">

**Made with ❤️ for HarmonyOS**

<!-- 底部装饰图占位 -->
<!-- ![Footer](docs/images/footer.png) -->

</div>
