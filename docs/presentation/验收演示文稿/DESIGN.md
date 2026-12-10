# DESIGN.md · 高校学生活动全流程管理系统 验收演示文稿

## Step 1 需求对齐

| 维度 | 结论 |
| --- | --- |
| 主题 | 面向课程验收答辩的项目成果汇报 |
| 目标 | 让验收老师快速确认需求覆盖、技术合理性、系统可运行性与实现亮点 |
| 受众 | 课程验收教师 / 助教 / 同班同学 |
| 受众认知 | 懂基本 Web 开发，但不了解本项目细节 |
| 页数 | 16 页（含封面、目录、3 张章节扉页、10 页内容、结束页） |
| 使用场合 | 课程验收现场演示，口头讲解配合投屏 |

---

## 全局视觉约定

### ① 画布与安全区
- 画布 1280×720；左右安全边距 60px，内容区宽 1160px（x=60..1220）
- 纵向四区：顶条 y0–10；页眉标题 y 40–124；内容区 y 140–650（高 510）；页脚 y 670–700
- 内容页母题：顶边 10px 主色实条 + 主标题下 1px 贯通细线（y=126），全篇位置一致
- 封面 / 章节扉页 / 结束页为仪式段，允许省略页脚与贯通细线

### ② 配色方案（学术蓝，全篇锁定一套）
| 槽位 | 色值 | 用途 |
| --- | --- | --- |
| 主色 | `#1E4FA8` | 顶条、编号、焦点强调、结论条底 |
| 深色 | `#0E3F8C` | 深色卡、章节扉页、重点 |
| 中色 / 辅色 | `#3D7BD9` | 图表第二色、描边、次级强调 |
| 强调色 | `#FFC107` | 核心数字 / 关键标签，单页 ≤1 处 |
| 警示色 | `#D9534F` | 风险 / 校验失败提示，单页 ≤3% |
| 底色 | `#FFFFFF` / `#F7F9FC` | 主背景 / 卡片浅底 |
| 浅色 | `#E8EFF8` / `#F0F5FC` | 卡片底、表头浅底 |
| 正文色 | `#1A2230` / `#4A5568` / `#8B97A8` | 主 / 副 / 辅助字 |
| 线框 | `#D6DCE5` | 描边、表格线 |

配色面积：主色族内容页 ≤5%，Hero 页 15–20%；强调色 + 警示色合计 ≤5%；金色 0。

### ③ 字体系统
- 中文：`Microsoft YaHei`（思源黑体不可得时的稳定替代）
- 西文：`Arial`
- 字号阶梯：封面中文主标 66 / 封面英文长标 24 / 章节大数字 200 / 页面主标 34 / 卡内标题 24 / 正文 22 / 表格 18–20 / 注释与页脚 14–16

### ④ 视觉母题
- 顶边 10px 主色实条 + 主标题下贯通 1px 细线，仅落主标题一处
- 页脚左下：单位灰字「程序设计综合实训 · 项目验收」；右下：页码 `NN / 16`（主色）

### ⑤ 配图清单（跨页全局）
L1 全部为「真实项目图表 / 流程结构图」这一类，全篇统一，无 3D、卡通、营销插画。

| 文件 | 用途 | 生成方式 | 真实内容 | 使用页 |
| --- | --- | --- | --- | --- |
| `assets/module_diagram.png` | 功能模块主视觉 | material（项目已生成） | 管理端 5 模块 + 参与端 3 模块 | P5 |
| `assets/architecture.png` | 架构主视觉 | material | 五层分层架构图 | P8 |
| `assets/er_diagram.png` | 数据库主视觉 | material | 6 张表 ER 关系图 | P9 |
| `assets/ui_design.png` | 界面主视觉 | material | 8 个主要界面草图 | P13 |

四张图均已逐张核对：内容正确、清晰无水印、比例适配、风格一致（蓝绿配色的结构化图表）。

---

## 逐页设计

### P1 封面
- type cover / role hero / rhythm peak
- layout：学术封面（主色顶条 + 居中论文式标题 + 底部信息条）
- visual：无位图，靠排版与色块建立视觉焦点
- density：字数约 60 / 图片 0 / 留白约 35%
- description：中文主标「高校学生活动全流程管理系统」、英文长标、副标「程序设计综合实训 · 项目验收汇报」、汇报人「项目小组（3 人）」、日期「2026 年 12 月」
- anti_pattern：禁烟花、印章、人物大头照、多彩渐变

### P2 目录
- type catalog / role supporting / rhythm transition
- layout：左侧深色编号栏 + 右侧条目说明
- visual：01/02/03 编号色块
- density：字数约 90 / 图片 0 / 留白约 30%
- description：三部分——01 项目概述、02 技术方案、03 实现与验证，各配一句摘要
- anti_pattern：禁圆球编号、禁英文比中文抢眼

### P3 章节扉页 01 项目概述
- type section / role transition / rhythm transition
- layout：大数字 01 + 标题 + 3 个要点
- visual：巨型数字 01（主色浅底）
- density：字数约 70 / 图片 0 / 留白约 40%
- anti_pattern：禁四卡片预览、禁 PART 01 字样

### P4 项目背景、目标与用户角色
- type content / role supporting / rhythm valley
- layout：上部问题—目标对照双栏 + 下部两类用户对照卡 + 底部结论条
- visual：FAIcon 图标 + 双栏卡片
- density：字数约 300 / 图片 0 / 留白约 18%
- description：讲清痛点（信息分散、人工统计、签到难核验）、目标（一条闭环）、管理员与参与人两类角色差异
- anti_pattern：禁大段连续文字、禁无结论的卡片堆

### P5 功能模块总览
- type content / role supporting / rhythm valley
- layout：5d 大图配文（左 63% 图 + 右 37% 说明）
- visual：L1 `assets/module_diagram.png`，左侧主视觉
- density：字数约 240 / 图片 1 张 / 留白约 15%
- description：真实功能模块图，右侧解释管理端 5 模块与参与端 3 模块及共享后端
- anti_pattern：禁裁切图中文字、禁把图缩到 50% 以下

### P6 核心业务流程闭环
- type content / role supporting / rhythm valley
- layout：F1 流程链，6 节点两行 + 底部结论条
- visual：编号节点 + 箭头连接
- density：字数约 270 / 图片 0 / 留白约 18%
- description：创建→发布→生成宣传页→报名校验→动态签到→统计，突出每个节点的校验点
- anti_pattern：禁把流程做成等宽无信息卡片、禁超 7 步

### P7 章节扉页 02 技术方案
- type section / role transition / rhythm transition
- layout：同 P3，大数字 02
- visual：巨型数字 02
- density：字数约 70 / 图片 0 / 留白约 40%
- anti_pattern：同 P3

### P8 系统技术架构
- type content / role supporting / rhythm valley
- layout：5d 大图配文（左 63% 图 + 右 37% 分层解读）
- visual：L1 `assets/architecture.png`
- density：字数约 250 / 图片 1 张 / 留白约 15%
- description：真实五层架构图，右侧逐层说明表现层、接入层、业务逻辑层、数据访问层、数据存储层
- anti_pattern：禁把架构图缩略成装饰、禁与 P5 版式完全相同（图宽略有差异 + 右侧结构不同）

### P9 数据库设计
- type content / role supporting / rhythm valley
- layout：5d 大图配文（左 66% 图 + 右 34% 设计要点）
- visual：L1 `assets/er_diagram.png`
- density：字数约 240 / 图片 1 张 / 留白约 15%
- description：真实 ER 图，右侧说明 6 张表关系、状态不落库、唯一约束、逻辑删除、第三范式
- anti_pattern：禁图中文字被遮挡、禁堆砌字段清单

### P10 关键设计：一致性与安全
- type content / role supporting / rhythm valley
- layout：5h 关键词矩阵 2×3 + 底部结论条
- visual：编号方块 + 浅色卡
- density：字数约 360 / 图片 0 / 留白约 14%
- description：状态实时计算、悲观锁+唯一约束、乐观锁、逻辑删除、JWT+BCrypt、HMAC 恒定时间比较，六项各配一句依据
- anti_pattern：禁多张深色实色卡、禁无区分的均分卡片

### P11 章节扉页 03 实现与验证
- type section / role transition / rhythm transition
- layout：同 P3，大数字 03
- visual：巨型数字 03
- density：字数约 70 / 图片 0 / 留白约 40%
- anti_pattern：同 P3

### P12 动态二维码签到实现
- type content / role hero / rhythm peak
- layout：左侧凭证结构与签发/校验流程，右侧 30 秒 KPI + 校验规则列表 + 结论条
- visual：CodeBlock 凭证格式 + 巨型数字 30（数据黄强调）
- density：字数约 300 / 图片 0 / 留白约 20%
- description：讲清 token 结构、后端每 30 秒签发、五项校验、无静态旁路、恒定时间比较，落「比静态码更难转发冒用」的判断
- anti_pattern：禁把 30 这个数字塞进窄框与文字同行、禁等宽卡片横排

### P13 系统界面展示
- type content / role supporting / rhythm valley
- layout：5d 大图配文（左 60% 图 + 右 40% 说明）
- visual：L1 `assets/ui_design.png`
- density：字数约 230 / 图片 1 张 / 留白约 15%
- description：真实界面草图，右侧分管理端（桌面）与参与端（手机单列）说明
- anti_pattern：禁把 8 个界面拆成小卡片、禁遮挡图中文字

### P14 测试验证与结果
- type content / role supporting / rhythm valley
- layout：上部 KPI 三联数 + 下部验收清单表 + 底部结论
- visual：KPI 数字 14/6/17 + Table
- density：字数约 280 / 图片 0 / 留白约 16%
- description：14 个后端单元测试通过、6 张表、17 个接口，配 6 项关键验收点及结果，说明构建通过
- anti_pattern：禁只摆数字不下判断、禁表格铺满无结论

### P15 总结与展望
- type content / role supporting / rhythm valley
- layout：5a 双栏对照（实训收获 / 后续改进）+ 底部结论条
- visual：左右两张浅描边卡 + 中央连接
- density：字数约 340 / 图片 0 / 留白约 16%
- description：收获四条（业务规则在服务端、数据库约束兜底、安全前置、工程协作）；改进三条（审计看板、多维签到可信度、CI 自动化测试）
- anti_pattern：禁空泛口号、禁对称罗列 N 大优势的营销标题

### P16 结束页
- type ending / role hero / rhythm peak
- layout：延续封面体系，居中「感谢聆听 · 敬请批评指正」+ 项目名 + 小组
- visual：主色顶条 + 大字排版
- density：字数约 40 / 图片 0 / 留白约 45%
- anti_pattern：禁烟花、金装饰、印章

---

## 完成检查
- [x] 封面 / 目录 / 章节扉页 / 结束页无页脚页码
- [x] 章节扉页 3 张 = 目录声明 3 部分，编号 01/02/03 连续
- [x] 内容页均有标题、主体、结论三层，且组件 ≥3 类
- [x] L1 视觉类型统一为「项目真实图表 / 结构图」
- [x] 数据均可追溯：14 个测试、6 张表、17 个接口、30 秒刷新，均可在本项目 README / 代码中核对
- [x] 未杜撰公式、虚构数据或编造引用
