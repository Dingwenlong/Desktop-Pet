# Unity 6.5 性能修复设计

## 目标与边界

在不降低纹理清晰度、模型精度、物理效果或渲染分辨率的前提下，使 Phase 1 Koharu 运行原型通过既定性能门禁：稳定内存不超过 600 MB、平均 CPU 不超过 5%、总帧率不低于 29 FPS，并且至少 95% 的一秒窗口达到 27 帧。

本轮继续使用 Unity `6000.5.8f1`。只有当 Unity 6.5 的帧调度与窗口调用优化没有形成可信 canary 时，才考虑 Unity 6.3 对照。不得开始蓝汐原画、拆层、绑定或 Cubism PRO 激活。

验证只能操作脚本创建的 `LanxiPhase1Target` 和本次启动的精确 PID；不读取、截图或操作 ChatGPT/Codex。

## 已确认的性能证据

- 完整 600 秒基线为 `20.376535 FPS / 6.938176% CPU`，内存通过。
- 同一构建、目标缺失时为约 `24.89 FPS / 6.56% CPU`；安全目标存在时为约 `22.25 FPS / 6.89% CPU`。持续停靠跟随是可测量的次要成本，但不是唯一根因。
- `Medium` 质量档约 `25.60 FPS`，`Low` 质量档反而约 `17.53 FPS`。降低质量不能解决问题，也不允许作为交付方案。
- 安全目标场景下，宠物进程的 Windows GPU Engine 平均占用约 `2.54%`，峰值约 `2.71%`，不存在 GPU 饱和证据。
- Windows 独立构建默认质量档是 `Ultra`，其中 `vSyncCount=1`；此时 Unity 会忽略 `Application.targetFrameRate=30`。当切换到 `vSyncCount=0` 的现有质量档后，30 FPS 软件限帧路径表现更差。
- `FollowTarget` 在窗口已经静止时仍每帧读取窗口位置并调用 `SetWindowPos`，属于可以无损消除的重复系统调用。

因此当前最强假设是：主要问题在 Unity/Windows 帧调度组合，静止状态下的重复窗口移动调用进一步放大 CPU 与帧时间成本；不是纹理、渲染分辨率或 GPU 能力不足。

## 方案选择

### 采用：诊断矩阵后固化帧调度，并消除静止窗口写入

先增加受限的诊断参数，保持同一个 `Ultra` 质量档，仅改变 `vSyncCount` 与 `targetFrameRate`，用短时安全矩阵确定最佳组合。随后把通过 canary 的组合固化为 Windows 运行默认值。停靠逻辑只在计算出的下一位置与当前窗口位置不同时调用 `MoveTo`。

优点是每次只改变一个变量、不牺牲画质，并能用现有性能门禁直接证伪。缺点是需要一次诊断构建和多组短时运行。

### 不采用：直接关闭 vSync 并把目标帧率改为 60

这个方案改动最少，但当前没有证据证明 `60` 是这台机器上的正确补偿值；直接固化属于猜测，可能提高 CPU 或产生新的帧抖动。

### 暂缓：立即切换 Unity 6.3

当前证据尚未指向 Unity 6.5 特有回归。立即切换会扩大 SDK、构建和运行矩阵，且不能解释重复窗口调用与帧调度配置冲突。

## 组件与数据流

### 运行参数

`PrototypeRuntimeOptions` 增加两个仅用于本地验证的参数：

- `--lanxi-vsync=<0..4>`
- `--lanxi-target-fps=<30..120>`

两者必须同时出现，并且只允许在 `--lanxi-metrics` 已启用、目标进程恰为 `LanxiPhase1Target` 或 `LanxiPhase1TargetMissing` 时使用。重复、缺失配对、越界或生产目标组合全部 fail closed。默认启动行为在诊断阶段保持不变。

`PrototypeBootstrap` 在创建 Win32 适配器前应用诊断覆盖。`PrototypePerformanceProbe` 的首条遥测记录实际生效的质量档、vSync、目标帧率和屏幕刷新率，防止根据命令行意图误判实际状态。

### 帧调度矩阵

新增安全验证脚本，对同一构建、同一 `Ultra` 质量档、同一副屏位置依次运行：

1. 当前默认值；
2. vSync 1 / target 30；
3. vSync 0 / target 30；
4. vSync 0 / target 45；
5. vSync 0 / target 60；
6. 如果前五组没有任何一组达到 29 FPS，再运行 vSync 0 / target 90。

每组至少 20 秒，舍弃最初 3 个遥测窗口，记录精确 PID 的 CPU、内存、响应状态和 `LANXI_METRICS`。脚本只输出 `Diagnostic`，不能关闭 Gate 1。候选组合必须同时达到：总帧率 `>=29 FPS`、平均 CPU `<=5%`、至少 90% 的诊断窗口达到 27 帧；没有候选时不得固化生产默认值。候选固化后，单独的 60 秒 canary 必须按正式的 95% 帧窗口比例复验。

若所有组合都失败，不继续猜测参数；下一步改为 Unity Development Player + ProfilerRecorder 的受限采样，再决定是否进行 Unity 6.3 A/B。

### 停靠移动

`FollowTarget` 保留现有阻尼算法、锚点和 DPI 逻辑。它先计算 `nextPosition`，仅当 `nextPosition != pet.TopLeft` 时调用 `overlayWindow.MoveTo(nextPosition)`。目标窗口真实移动时仍逐帧跟随；达到目标后停止无意义的 `SetWindowPos`。

该判断必须通过纯逻辑单元测试覆盖“静止不写入”和“移动继续写入”，并由现有安全矩阵覆盖移动、缩放、最小化、恢复与新 PID 恢复行为。

## 实施顺序

1. 为诊断参数、配对约束和生效配置遥测编写失败测试。
2. 最小实现参数解析与诊断矩阵脚本，构建一次诊断产物。
3. 运行帧调度矩阵，选择或否决候选配置。
4. 为静止移动抑制编写失败测试并实施单点优化。
5. 固化唯一通过 canary 的帧调度配置；若没有候选通过，停止在性能分析边界。
6. 运行 EditMode、PlayMode、构建、安全 smoke、14 项桌面矩阵和短时 canary。
7. canary 可信后运行完整 600 秒性能门禁，并更新最小决策状态。

## 错误处理与回退

- 任一未知或不安全诊断参数在触碰窗口前终止启动。
- 任一测试进程异常退出、PID/路径不一致、遥测缺失或清理失败，当前样本直接失败。
- 诊断值不写入 PlayerPrefs、注册表、环境变量或项目外配置。
- canary 不满足趋势条件时不运行 600 秒，不降低门禁阈值。
- 完整门禁失败时继续保留 Gate 1；Unity 6.3 仍只是下一轮受控实验。

## 验收标准

- 所有新增测试先红后绿，现有 Unity 测试无回归。
- 诊断矩阵保持 `Ultra`、420 x 640、D3D11 和同一 Koharu 模型。
- 静止停靠不再调用 `SetWindowPos`，目标移动时原有弹簧跟随不变。
- 安全桌面矩阵继续全部通过，无遗留进程。
- 只有新的 600 秒结果同时满足四项固定阈值，Gate 1 才能关闭。

## Beta Git 交付

目标 GitHub 仓库当前为空，本地也尚未配置远端。Gate 1 通过后：

1. 将远端 `origin` 设置为 `https://github.com/Dingwenlong/Desktop-Pet.git`；
2. 从最终验证过的源码树创建一个不携带本地增量历史的干净根提交；
3. 作者与提交者均使用 `Dingwenlong <1928684991@qq.com>`；
4. 推送 `beta` 分支并创建 `v0.1.0-beta.1` 标签；
5. 只推送源码与项目文档，不推送 `.local`、SDK/Core、Koharu 第三方字节、构建缓存或本机证据；
6. 本阶段不创建正式 GitHub Release，也不声称正式版完成。
