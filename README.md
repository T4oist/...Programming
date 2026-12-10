# 高校学生活动全流程管理系统

面向讲座、宣讲会、就业指导会等高校学生活动的 Web 系统。它把活动的 **创建 → 查询 → 发布 → 报名 → 签到 → 统计** 串成一条完整流程。

这份 README 按“小白也能看懂”的目标编写：先告诉你怎么把项目跑起来，再按文件一层一层解释代码为什么这样写。你不需要一开始懂所有术语，先把项目跑起来，再回头看代码会容易很多。

---

## 阅读路线（建议）

1. 先看「一、这个项目到底做了什么」，知道系统目标。
2. 按「四、环境准备」和「五、第一次运行」把项目跑起来。
3. 看「七、一次完整流程是怎么走的」，理解业务主线。
4. 再按「八、后端代码详解」「九、前端代码详解」逐层读源码。
5. 遇到报错时直接跳到「十二、常见问题排查」。

---

## 目录

- [一、这个项目到底做了什么](#一这个项目到底做了什么)
- [二、技术栈用大白话讲](#二技术栈用大白话讲)
- [三、项目目录地图](#三项目目录地图)
- [四、环境准备](#四环境准备)
- [五、第一次运行](#五第一次运行)
- [六、数据库是怎么设计的](#六数据库是怎么设计的)
- [七、一次完整流程是怎么走的](#七一次完整流程是怎么走的)
- [八、后端代码详解](#八后端代码详解)
- [九、前端代码详解](#九前端代码详解)
- [十、接口清单](#十接口清单)
- [十一、关键设计为什么这么做](#十一关键设计为什么这么做)
- [十二、常见问题排查](#十二常见问题排查)
- [十三、公网演示（内网穿透，可选）](#十三公网演示内网穿透可选)
- [十四、如果你想继续改代码](#十四如果你想继续改代码)
- [十五、测试与验收清单](#十五测试与验收清单)
- [十六、三人分工建议](#十六三人分工建议)

---

## 一、这个项目到底做了什么

系统里有两类人：

| 角色 | 要不要注册 | 能做什么 |
|---|---|---|
| 活动管理员 | 要登录 | 创建、查询、发布、编辑、删除活动；查看报名名单；查看统计；生成签到二维码 |
| 参与人 | 不用注册 | 打开宣传页或扫报名二维码；填写姓名、手机号、学院报名；扫码签到 |

一句话理解：

> 管理员在后台安排活动，系统生成宣传页和二维码；学生扫码报名；现场再扫动态二维码签到；管理员能看到谁报名、谁签到。

核心功能包括：

- 活动创建、编辑、发布、逻辑删除；
- 活动列表多条件筛选：类型、状态、时间范围、关键字；
- 发布后生成宣传页 `/a/{活动ID}`，报名地址稳定不变；
- 报名校验：活动是否有效、信息格式是否正确、是否重复报名、人数是否已满；
- 动态二维码签到：二维码每 30 秒刷新，防止转发静态码虚假签到；
- 管理端记录关键操作日志；
- 报名、签到统计。

---

## 二、技术栈用大白话讲

可以把整个系统想象成一家餐厅：

- **前端**是“点餐大厅和菜单”，用户直接看到、直接操作；
- **后端**是“后厨”，负责判断请求是否合法、处理业务、操作数据库；
- **数据库**是“仓库”，负责长期保存活动、报名、签到等数据。

| 技术 | 用在什么地方 | 小白理解 |
|---|---|---|
| Vue 3 | 前端页面 | 用组件拼出网页，数据变化时页面自动更新 |
| Vite | 前端开发/打包工具 | 启动本地网站、把源码打包成 `dist` |
| Element Plus | 前端 UI 组件库 | 现成的按钮、表格、表单、弹窗 |
| Vue Router | 前端路由 | 根据网址显示不同页面，如 `/login`、`/admin/activities` |
| Axios | 前端发请求 | 帮浏览器调用后端接口 |
| qrcode | 前端生成二维码 | 把签到链接画成二维码图片 |
| Spring Boot | 后端框架 | 快速启动一个 Java Web 服务 |
| MyBatis-Plus | Java 操作数据库 | 不用手写大量 SQL 也能增删改查 |
| Spring Validation | 参数校验 | 自动检查“不能为空”“长度是否合法”等 |
| MySQL 8 | 数据库 | 存管理员、活动、报名、签到、日志 |
| JWT | 管理员登录凭证 | 类似门禁卡：登录后发卡，之后带卡访问 |
| BCrypt | 密码加密 | 数据库不存明文密码 |
| HMAC | 动态二维码签名 | 防止别人随便伪造签到码 |

---

## 三、项目目录地图

```text
.                                   # 项目根目录
├── README.md                       # 你正在看的说明书
├── .env.example                    # 环境变量模板：换机器/部署时照着填（数据库、密钥、地址）
├── .gitignore                      # 忽略本地私密配置、构建产物等
├── scripts/                        # 一键启动脚本（统一放这里，根目录保持清爽）
│   ├── run.sh                      # macOS / Linux / Git Bash（--tunnel 开启内网穿透）
│   ├── run.bat                     # Windows 双击入口（转发参数给 run.ps1，支持 -Tunnel）
│   └── run.ps1                     # Windows 启动核心：读取 .env、可选内网穿透并启动前后端
├── docs/                           # 文档与交付物
│   ├── diagrams/                   # 架构图、ER 图、模块图、界面草图
│   ├── requirements/               # 实训题目及要求
│   ├── report/                     # 程序设计综合实训报告
│   └── presentation/               # 验收演示文稿（PPT 源文件与成品）
│
├── backend/                        # 后端：Java / Spring Boot
│   ├── pom.xml                     # Maven 依赖清单（后端需要哪些库）
│   ├── mvnw / mvnw.cmd             # Maven 包装器：不用单独安装 Maven
│   └── src/main/
│       ├── java/com/xidian/activity/
│       │   ├── ActivitySystemApplication.java  # 后端启动入口
│       │   ├── common/          # 统一返回、错误码、业务异常、状态枚举、全局异常处理
│       │   ├── config/          # CORS、JWT 拦截器、JWT 工具、MyBatis-Plus 配置
│       │   ├── controller/      # 接口入口：接收前端请求
│       │   ├── dto/             # 请求/响应数据对象：接口之间传递的“快递盒”
│       │   ├── entity/          # 数据库表对应的 Java 类
│       │   ├── mapper/          # 数据库访问层：操作表
│       │   ├── service/         # 业务逻辑层：真正的业务规则都在这里
│       │   └── util/            # 工具类：动态二维码 HMAC 等
│       └── resources/
│           ├── application.yml  # 后端公共配置
│           └── db/
│               ├── schema.sql   # 建表脚本
│               └── data.sql     # 初始化管理员、学院、示例活动
│
└── frontend/                       # 前端：Vue 3
    ├── package.json                # npm 依赖和启动脚本
    ├── vite.config.js              # 前端端口、代理、局域网/隧道访问配置
    └── src/
        ├── main.js                 # 前端启动入口
        ├── App.vue                 # 根组件
        ├── api/
        │   ├── index.js            # Axios 统一封装：带 token、处理 401
        │   └── modules.js          # 所有接口函数集中在这里
        ├── router/index.js         # 页面路由和登录守卫
        ├── utils/auth.js           # token 校验、清理、安全跳转
        └── views/
            ├── admin/              # 管理端页面
            │   ├── LoginView.vue
            │   ├── LayoutView.vue
            │   ├── ActivityListView.vue
            │   ├── ActivityEditView.vue
            │   ├── ActivityDetailView.vue
            │   ├── CheckinBoardView.vue
            │   └── ProfileView.vue
            └── public/             # 参与人免登录页面
                ├── PromoView.vue
                ├── SignupView.vue
                └── CheckinView.vue
```

后端测试在：

```text
backend/src/test/java/com/xidian/activity/
├── common/ActivityStatusTest.java       # 测活动状态计算
├── dto/ActivityRequestTest.java         # 测活动时间参数校验
└── util/DynamicQrUtilTest.java          # 测动态二维码签名与过期
```

---

## 四、环境准备

你需要准备 4 样东西：

| 软件 | 推荐版本 | 用途 | 必须吗 |
|---|---|---|---|
| JDK | 17 或以上 | 编译、运行后端 | 必须 |
| MySQL | 8.0 | 存数据 | 必须 |
| Node.js | 18 或以上，推荐 22 | 运行前端 | 必须 |
| Git | 任意较新版本 | 拉取/提交代码 | 建议 |

说明：

- 后端自带 Maven Wrapper（`mvnw` / `mvnw.cmd`），所以**不用单独安装 Maven**。
- 前端第一次运行需要执行 `npm install` 下载依赖。
- 如果 JDK 是 25/27 等高版本，项目里 Lombok 已升级到兼容版本，通常可以直接跑。

---

## 五、第一次运行

下面命令默认你已经在项目根目录。

> **Windows 一键启动**：完成下面的数据库初始化和 `.env` 配置后，以后每次开发直接双击 `scripts\run.bat`（或执行 `scripts\run.bat -DryRun` 自检）。脚本会自动加载根目录 `.env`、检查前端依赖并分别启动后端和前端；关闭对应窗口即停止服务。需要手机用流量访问时，执行 `scripts\run.bat -Tunnel`，或双击后按提示输入 `y` 开启内网穿透。macOS / Linux / Git Bash 用 `./scripts/run.sh`（加 `--tunnel` 开启内网穿透）。

### 1. 初始化数据库

建表脚本会删除同名数据库后重建，请确认本地没有重要数据：

```bash
# 必须加 --default-character-set=utf8mb4，否则中文姓名可能报 Data too long
mysql --default-character-set=utf8mb4 -u root -p < backend/src/main/resources/db/schema.sql
mysql --default-character-set=utf8mb4 -u root -p < backend/src/main/resources/db/data.sql
```

如果你用图形化工具，也可以手动打开这两个文件执行：

- `schema.sql`：建库、建表；
- `data.sql`：插入初始管理员、学院字典、示例活动。

初始管理员账号：

```text
用户名：admin
密码：admin123
```

登录成功后建议立刻到「个人中心」修改密码。

> `data.sql` 里的示例活动时间是写死的，时间可能已经过期。演示时建议新建活动，把开始时间、结束时间、报名截止时间设成未来时间。

### 2. 填写配置（统一用 .env，推荐一键启动）

本项目**只通过项目根目录的 `.env` 文件配置**，前后端共用同一份，不再使用其他配置方式。

**最简单：直接一键启动**（推荐）。在项目根目录执行：

```bash
# macOS / Linux / Git Bash
./scripts/run.sh
```

```bat
:: Windows：双击 scripts\run.bat，或在 cmd 中执行
scripts\run.bat
```

脚本会自动完成：若没有 `.env` 则从 `.env.example` 生成并提示填写 → 加载环境变量 → 检查并安装前端依赖 → 同时启动后端（端口由 `SERVER_PORT` 决定，默认 8080）和前端（5173）。首次运行按提示编辑 `.env` 后重新执行即可。

- 后端端口由 `.env` 的 `SERVER_PORT` 控制，默认 8080；如果 8080 被其他软件占用（例如 Steam 的远程调试），改成 8081，并把 `VITE_API_TARGET` 改成 `http://localhost:8081`。本机当前已设为 8081。
- Windows 下 `scripts\run.bat` 只是启动器，绕过 PowerShell 执行策略后调用同目录的 `run.ps1`（真正干活的脚本）；若双击一闪而过，可在 cmd 里执行 `scripts\run.bat` 看报错。
- 只想自检配置是否正确、不启动服务：Windows 执行 `scripts\run.bat -DryRun`（macOS/Linux 暂无该开关），会打印各变量解析结果（密钥只显示前 12 位）。
- **需要公网演示 / 手机用 4G、5G 流量访问**：执行 `scripts\run.bat -Tunnel`（Windows）或 `./scripts/run.sh --tunnel`（macOS/Linux）；双击 `run.bat` 时也会先询问是否开启，不想被询问可用 `-NoTunnel` / `--no-tunnel` 跳过。脚本会自动安装缺失的 cloudflared、拉起 Cloudflare 临时隧道，并把**本次运行**的 `PUBLIC_BASE_URL` 指向隧道地址，无需手动改 `.env`。详见「十三、公网演示」。
- 关闭对应窗口即停止该服务；数据库需提前就绪。

**手动方式**：先复制模板并填写，再分别启动前后端。

```bash
cp .env.example .env        # Windows: copy .env.example .env
# 编辑 .env，改好 DB_PASSWORD、JWT_SECRET、QR_SECRET、PUBLIC_BASE_URL、SERVER_PORT、VITE_API_TARGET 等
```

- 后端 `application.yml` 用 `${DB_URL}` 这类占位符读取环境变量，启动前需让变量在当前终端生效：
  - macOS / Linux / Git Bash：`set -a && source .env && set +a`
  - Windows PowerShell：
    ```powershell
    Get-Content .env | ForEach-Object {
      if ($_ -match '^\s*[^#].*=') {
        $k, $v = $_ -split '=', 2
        [Environment]::SetEnvironmentVariable($k.Trim(), $v.Trim().Trim('"'), 'Process')
      }
    }
    ```
- 前端无需手动加载：`vite.config.js` 会直接从项目根目录的 `.env` 读取 `VITE_` 前缀变量。

`.env` 已被 `.gitignore` 忽略，不会提交到仓库。所有变量的含义见 `.env.example` 里的注释。

### 3. 启动后端

Windows PowerShell：

```powershell
cd backend
.\mvnw.cmd spring-boot:run
```

macOS / Linux：

```bash
cd backend
./mvnw spring-boot:run
```

启动成功后，后端地址是：

```text
http://localhost:8080
```

你可以打开 `http://localhost:8080/api/public/colleges` 测试，能看到学院列表 JSON 就说明后端正常。

### 4. 启动前端

新开一个终端窗口：

```bash
cd frontend
npm install
npm run dev
```

启动成功后，前端地址是：

```text
http://localhost:5173
```

浏览器打开这个地址，用 `admin / admin123` 登录。

### 5. 开发时端口关系

| 服务 | 地址 | 作用 |
|---|---|---|
| 后端 | `http://localhost:8080` | 提供 `/api/**` 接口 |
| 前端 | `http://localhost:5173` | 用户看到的网页 |
| Vite 代理 | `/api` → `http://localhost:8080` | 让前端请求不跨域 |

前端 `vite.config.js` 已配置代理，所以代码里写 `/api/public/colleges`，实际会被转发到 `http://localhost:8080/api/public/colleges`。

---

## 六、数据库是怎么设计的

一共 6 张表：

| 表名 | 作用 | 通俗理解 |
|---|---|---|
| `admin` | 管理员账号 | 后台登录的人 |
| `college` | 学院字典 | 报名下拉框的可选学院 |
| `activity` | 活动主表 | 活动本身的信息 |
| `enrollment` | 报名表 | 谁报了哪个活动 |
| `check_in` | 签到表 | 谁已经签到了 |
| `operation_log` | 操作日志 | 管理员做过什么 |

关系可以简化为：

```text
admin  ──< activity ──< enrollment ──< check_in
  │                         │
  └──< operation_log        └──> college
```

解释：

- 一个管理员可以创建多个活动；
- 一个活动可以有很多报名记录；
- 一条报名记录最多对应一条签到记录；
- 报名记录通过 `college_id` 关联学院；
- 操作日志可以记录某个管理员对某个活动做了什么。

几个重要设计：

1. **活动状态不存数据库**  
   状态由 `ActivityStatus.java` 根据服务器时间和 `published / signup_deadline / end_time` 实时计算。这样不会出现“数据库里写报名中，但页面显示已截止”的不一致。

2. **逻辑删除**  
   活动删除不是物理删除，而是把 `deleted` 设置为 1。这样公开入口立刻失效，但历史报名和签到数据还能追溯。

3. **报名防重复有两层**  
   - 应用层：事务内先查同一活动下姓名或手机号是否重复；
   - 数据库层：`(activity_id, name)` 和 `(activity_id, phone)` 两个唯一索引兜底。

4. **签到唯一性**  
   `check_in.enrollment_id` 有唯一索引，所以一条报名最多签到一次。

5. **满足第三范式**  
   学院名称放在 `college` 表，报名表只存 `college_id`；报名人数、签到率不落库，而是查询时实时算。

---

## 七、一次完整流程是怎么走的

```text
管理员登录
  ↓
创建活动（未发布）
  ↓
发布活动
  ↓
系统生成宣传页地址 /a/{id}
  ↓
参与人扫码/打开链接 → 查看活动详情
  ↓
填写姓名、手机号、学院 → 提交报名
  ↓
后端校验：活动有效 / 格式正确 / 不重复 / 未满额
  ↓
写入 enrollment
  ↓
管理员打开签到看板 → 后端签发 30 秒有效的动态 token
  ↓
前端用 token 生成二维码
  ↓
参与人扫码 → 输入手机号 → 提交签到
  ↓
后端校验：活动有效 / token 正确且未过期 / 时间窗 / 已报名
  ↓
写入 check_in，完成签到
```

这条主线对应到代码，就是从：

- 前端 `ActivityListView.vue` / `PromoView.vue` / `SignupView.vue` / `CheckinView.vue`
- 到 `api/modules.js`
- 到后端 `AdminActivityController.java` / `PublicController.java`
- 到 `ActivityService.java` / `EnrollmentService.java` / `CheckInService.java`
- 最后到 `mapper` 和 MySQL。

---

## 八、后端代码详解

后端采用典型分层结构：

```text
浏览器
  ↓
Controller（接请求）
  ↓
Service（做业务判断）
  ↓
Mapper（操作数据库）
  ↓
MySQL
```

为什么要分层？

> Controller 只负责“接电话”，Service 负责“做决定”，Mapper 负责“取东西/放东西”。这样代码不会揉成一团，也方便测试和复用。

### 8.1 启动类：`ActivitySystemApplication.java`

```java
@SpringBootApplication
public class ActivitySystemApplication {
    public static void main(String[] args) {
        SpringApplication.run(ActivitySystemApplication.class, args);
    }
}
```

`@SpringBootApplication` 会自动扫描当前包及其子包下的组件。所以类要放在 `com.xidian.activity` 包下面，否则可能扫不到。

### 8.2 `common/`：统一返回结果和错误

#### `Result.java`

所有接口都返回统一格式：

```json
{
  "code": 0,
  "message": "success",
  "data": { ... }
}
```

- `code = 0` 表示成功；
- `code != 0` 表示业务失败；
- `data` 是真正的数据。

前端 `api/index.js` 会自动拆包：成功后直接返回 `data`，失败则弹出 `message`。

#### `ErrorCode.java`

错误码集中管理，例如：

```java
SIGNUP_DUPLICATE(43003, 400, "该姓名或手机号已报名，请勿重复提交")
SIGNUP_FULL(43004, 400, "报名人数已满")
CHECKIN_TOKEN_EXPIRED(44004, 400, "二维码已刷新，请重新扫码")
```

好处是：错误信息统一，不会这里写“重复报名”，那里写“已经报过了”。

#### `BusinessException.java` 和 `GlobalExceptionHandler.java`

业务代码里遇到错误时直接抛：

```java
throw new BusinessException(ErrorCode.SIGNUP_FULL);
```

全局异常处理器会把它转成统一响应，前端就能直接显示友好提示。

#### `ActivityStatus.java`

活动状态只有 4 种：

```java
DRAFT        // 未发布
SIGNUP_OPEN  // 报名中
CLOSED       // 已截止
FINISHED     // 已结束
```

计算逻辑在 `ActivityStatus.of(...)`：

```text
没发布 → 未发布
已发布且现在早于报名截止 → 报名中
已发布且过了报名截止但没过结束时间 → 已截止
过了活动结束时间 → 已结束
```

### 8.3 `config/`：登录、跨域、配置

#### `WebConfig.java`

做两件事：

1. 允许跨域（CORS），让前端可以调用后端；
2. 注册 JWT 拦截器，保护 `/api/admin/**`。

公开接口 `/api/public/**` 不拦截，因为参与人不用登录。

登录接口 `/api/admin/auth/login` 也被排除，否则还没拿到 token 就没法登录了。

#### `JwtUtil.java`

负责生成和解析 JWT。可以理解为：

> 管理员登录成功后，后端发一张有时效的门禁卡；之后每次访问管理端接口，前端都要在请求头里带上这张卡。

请求头格式：

```text
Authorization: Bearer eyJhbGciOiJIUzI1...
```

#### `JwtInterceptor.java`

拦截管理端请求：

1. 没有 `Authorization: Bearer ...` → 401；
2. token 解析失败 → 401；
3. 解析成功 → 把管理员 ID 放进 `request`，后续 Service 可以直接用。

### 8.4 `controller/`：接口入口

后端有两个主要 Controller：

#### `AdminActivityController.java`

路径前缀：

```text
/api/admin/activities
```

负责管理员活动管理，比如：

```java
@GetMapping
public Result<IPage<ActivityListItem>> list(@Valid ActivityListQuery query)

@PostMapping
public Result<Long> create(@Valid @RequestBody ActivityRequest req, HttpServletRequest request)

@PostMapping("/{id}/publish")
public Result<ActivityDetail> publish(@PathVariable Long id, HttpServletRequest request)
```

常见注解解释：

| 注解 | 作用 |
|---|---|
| `@RestController` | 告诉 Spring 这是接口类，返回 JSON |
| `@RequestMapping` | 统一路径前缀 |
| `@GetMapping` | 接收 GET 请求 |
| `@PostMapping` | 接收 POST 请求 |
| `@PathVariable` | 从网址里取参数，如 `/{id}` |
| `@RequestBody` | 从请求体里读 JSON |
| `@Valid` | 自动校验参数 |

#### `PublicController.java`

路径前缀：

```text
/api/public
```

负责参与人免登录接口：学院列表、活动详情、报名、签到。

它只返回公开信息，不会把报名名单等后台数据泄露出去。

### 8.5 `dto/`：请求和响应的“快递盒”

例如 `ActivityRequest.java` 用来接收创建/编辑活动的表单数据：

```java
@NotBlank(message = "活动名称不能为空")
private String title;

@NotNull(message = "人数上限不能为空")
@Min(value = 1, message = "人数上限必须为正整数")
private Integer capacity;
```

`@NotBlank`、`@Min` 等是 Spring Validation 提供的校验注解。参数不合法时，请求还没进 Service 就会被拦下。

有些校验更规则化，比如“报名截止不能晚于活动开始”，就写在 `validateTime()` 方法里，由 Service 调用。

### 8.6 `entity/`：数据库表的 Java 映射

例如 `Admin.java` 对应 `admin` 表：

```java
@TableName("admin")
public class Admin {
    private Long id;
    private String username;

    @JsonProperty(access = JsonProperty.Access.WRITE_ONLY)
    private String passwordHash;
}
```

重点是 `passwordHash`：

- 数据库里存的是 BCrypt 哈希，不是明文；
- `@JsonProperty(access = WRITE_ONLY)` 表示“只能写进去，不能序列化返回给前端”；
- 所以 `/api/admin/auth/profile` 不会把密码哈希带出去。

### 8.7 `mapper/`：数据库访问层

Mapper 是 Java 和 MySQL 之间的桥梁。

项目使用 MyBatis-Plus：

- 简单 CRUD 可以直接用；
- 复杂查询在 `ActivityMapper`、`EnrollmentMapper` 等接口里自定义。

例如报名需要：

- 查活动行并加锁；
- 统计报名人数；
- 查重复报名；
- 插入报名记录。

这些都由 Mapper 提供，Service 负责按顺序调用。

### 8.8 `service/`：业务逻辑层

这是最值得认真读的部分。

#### `ActivityService.java`

负责活动生命周期：

- `create()`：新建活动，初始状态未发布，写操作日志；
- `update()`：任意状态可编辑；人数上限不能小于已报名人数；用 `@Version` 乐观锁防止并发覆盖；
- `delete()`：逻辑删除；
- `publish()`：发布活动，第一次发布记录 `first_published_at`，重新生成不重置；
- `list()`：分页 + 多条件筛选；
- `detail()` / `publicDetail()`：管理端详情 / 公开详情；
- `enrollments()`：报名名单；
- `stats()`：报名人数、签到人数、签到率。

#### `EnrollmentService.java`

报名服务是整个系统并发控制的核心。

`signup()` 的执行顺序：

```text
1. 校验姓名 2~20 字符、手机号 11 位
2. selectByIdForUpdate 锁住活动行
3. 检查活动是否已发布、未删除、未截止
4. 检查学院是否启用
5. 同一活动下姓名或手机号是否重复
6. 当前报名人数是否小于容量
7. 插入报名记录
8. 如果命中唯一约束，转成“重复报名”提示
```

为什么要先锁活动行？

> 很多人同时报名时，如果大家都读到“还剩 1 个名额”，就可能都写进去，导致超卖。锁住活动行后，同一活动的报名会排队进行，名额判断才准确。

代码里还有日志脱敏：

```java
private String maskPhone(String phone) {
    return phone.substring(0, 3) + "****" + phone.substring(7);
}
```

日志里不会完整打印手机号。

#### `CheckInService.java`

签到服务分两部分。

**签发动态 token：**

```java
String token = dynamicQrUtil.generate(activityId, expireAt);
String checkinUrl = publicBaseUrl + "/checkin/" + activityId + "?token=" + token;
```

管理端签到看板每 30 秒拉取一次新 token，前端重新生成二维码。

**执行签到：**

```text
1. 活动必须存在且已发布
2. 校验动态 token：签名是否正确、是否过期
3. 当前时间必须在签到窗口内
4. 必须存在对应手机号报名记录
5. 插入签到记录；如果已签到，返回“请勿重复签到”
```

注意：签到没有静态旁路，所有签到都必须带动态 token。

#### `DynamicQrUtil.java`

动态二维码用的是无状态 HMAC 方案。

凭证格式：

```text
活动ID:过期时间戳:HMAC签名
```

例如：

```text
12:1796889000000:abcDEF123_...
```

服务端不存 token，验证时用同一个密钥重新算一遍签名：

- 签名不一致 → `INVALID`；
- 活动 ID 不匹配 → `INVALID`；
- 时间超过过期时间 → `EXPIRED`；
- 否则 → `OK`。

代码用 `MessageDigest.isEqual` 做恒定时间比较，比普通字符串比较更安全。

---

## 九、前端代码详解

前端采用 Vue 3 单页应用（SPA）：

> 浏览器先加载一个 `index.html`，之后切换页面时主要由 Vue Router 在前端切换组件，而不是每次都重新请求整个网页。

### 9.1 `main.js`

前端入口：

```js
import { createApp } from 'vue'
import ElementPlus from 'element-plus'
import router from './router'
import App from './App.vue'

createApp(App).use(router).use(ElementPlus).mount('#app')
```

意思是：

1. 创建 Vue 应用；
2. 装载路由和 Element Plus；
3. 把应用挂到 `index.html` 的 `<div id="app">` 上。

### 9.2 `App.vue`

根组件通常只放：

```vue
<template>
  <router-view />
</template>
```

`router-view` 会根据当前网址显示对应页面。

### 9.3 `router/index.js`

路由表定义了“网址对应哪个页面”。

管理端：

```text
/login                 登录页
/admin/activities      活动列表
/admin/activities/new  新建活动
/admin/activities/:id/edit  编辑活动
/admin/activities/:id       活动详情
/admin/checkin/:id     签到看板
/admin/profile         个人中心
```

公开页：

```text
/a/:id                 宣传页
/a/:id/signup          报名页
/checkin/:id           签到页
```

登录守卫：

```js
router.beforeEach((to) => {
  const valid = tokenValid(localStorage.getItem('token'))
  if (to.path.startsWith('/admin') && !valid) {
    return { path: '/login', query: { redirect: to.fullPath } }
  }
})
```

意思：访问 `/admin/**` 但没有有效 token，就跳转到登录页。

### 9.4 `api/index.js`

这是 Axios 的统一封装，很重要。

请求拦截器：

```js
const token = localStorage.getItem('token')
if (token) {
  config.headers.Authorization = `Bearer ${token}`
}
```

所以页面代码不需要每次手动写 token。

响应拦截器：

- 后端返回 `{ code, message, data }`；
- `code === 0`：直接返回 `data`；
- `code !== 0`：弹出错误提示；
- HTTP 401：清除登录态并跳登录页。

401 处理用了 `handling401` 标志位：

> 如果页面同时发 5 个请求，5 个请求都过期，不能弹 5 次“登录已过期”。标志位保证只处理一次。

### 9.5 `api/modules.js`

所有接口函数集中在这里，例如：

```js
export const listActivities = (params) => http.get('/admin/activities', { params })
export const getPublicActivity = (id) => http.get(`/public/activities/${id}`)
export const signup = (id, data) => http.post(`/public/activities/${id}/signup`, data)
```

页面只调用这些函数，不直接写 URL。

好处：

- 后端接口路径变了，只改一个文件；
- 接口调用一眼能看全；
- 团队协作用它当“接口契约”。

### 9.6 `utils/auth.js`

登录态工具：

- `tokenValid(token)`：检查 JWT 格式和过期时间；
- `safeRedirect(value)`：只接受以 `/admin` 开头的站内路径，防止开放重定向；
- `clearAuth()`：清除 token 和姓名；
- `adminName`：共享的管理员姓名，改名后布局实时更新。

注意：前端校验 token 只是“粗略检查”，真正的安全判断在后端拦截器。

### 9.7 管理端页面

| 文件 | 作用 |
|---|---|
| `LoginView.vue` | 输入账号密码，登录后保存 token，跳转到目标页面 |
| `LayoutView.vue` | 后台整体布局：侧边栏、顶栏、退出登录 |
| `ActivityListView.vue` | 活动表格、筛选、新建、编辑、删除、发布入口 |
| `ActivityEditView.vue` | 新建/编辑活动表单，提交前做基础校验 |
| `ActivityDetailView.vue` | 活动详情、报名名单、统计、报名二维码、发布按钮 |
| `CheckinBoardView.vue` | 定时拉取动态 token，用 qrcode 生成签到二维码 |
| `ProfileView.vue` | 查看/修改个人信息，修改密码 |

### 9.8 公开页面

| 文件 | 作用 |
|---|---|
| `PromoView.vue` | 活动宣传页，展示活动信息、报名入口 |
| `SignupView.vue` | 报名表单：姓名、手机号、学院 |
| `CheckinView.vue` | 扫码后进入，输入手机号完成签到 |

公开页面采用手机优先的单列布局。签到页会把 URL 里的 token 读取后清理地址栏参数，避免凭证长期暴露在地址栏。

---

## 十、接口清单

所有接口前缀都是 `/api`，统一返回 `{ code, message, data }`。

### 管理员账号

| 方法 | 路径 | 作用 | 要登录 |
|---|---|---|---|
| POST | `/admin/auth/login` | 登录 | 否 |
| GET | `/admin/auth/profile` | 查看个人信息 | 是 |
| PUT | `/admin/auth/profile` | 修改个人信息 | 是 |
| PUT | `/admin/auth/password` | 修改密码 | 是 |

### 管理端活动

| 方法 | 路径 | 作用 | 要登录 |
|---|---|---|---|
| GET | `/admin/activities` | 活动分页列表 | 是 |
| POST | `/admin/activities` | 新建活动 | 是 |
| GET | `/admin/activities/{id}` | 活动详情 | 是 |
| PUT | `/admin/activities/{id}` | 编辑活动 | 是 |
| DELETE | `/admin/activities/{id}` | 逻辑删除活动 | 是 |
| POST | `/admin/activities/{id}/publish` | 发布/重新生成宣传页 | 是 |
| GET | `/admin/activities/{id}/enrollments` | 报名名单 | 是 |
| GET | `/admin/activities/{id}/stats` | 报名/签到统计 | 是 |
| GET | `/admin/activities/{id}/checkin-token` | 获取动态签到凭证 | 是 |

### 公开接口

| 方法 | 路径 | 作用 | 要登录 |
|---|---|---|---|
| GET | `/public/colleges` | 启用的学院列表 | 否 |
| GET | `/public/activities/{id}` | 公开活动详情 | 否 |
| POST | `/public/activities/{id}/signup` | 提交报名 | 否 |
| POST | `/public/checkin` | 提交签到 | 否 |

---

## 十一、关键设计为什么这么做

### 为什么 activity 状态不存数据库？

状态会随时间自动变化。如果存数据库，就要写定时任务每秒更新，还容易出现页面和数据库不一致。现在由 `ActivityStatus.java` 按服务器时间实时计算，简单且一致。

### 为什么报名要“悲观锁 + 唯一约束”？

- 悲观锁 `SELECT ... FOR UPDATE`：让同一活动的并发报名排队，避免超卖；
- 唯一约束：即使应用层判断有漏网之鱼，数据库也会拒绝重复报名。

这是两层保险。

### 为什么编辑活动用乐观锁？

活动表有 `version` 字段。两个人同时编辑同一个活动时，后提交的人如果版本旧了，更新会失败，系统提示“操作冲突，请刷新后重试”。这可以避免后提交的人悄悄覆盖前面的修改。

### 为什么二维码每 30 秒刷新？

静态二维码可能被截图转发给没到场的人。动态 token 带过期时间，过期后二维码失效，能提高现场签到的真实性。

### 为什么前端校验了，后端还要校验？

浏览器里的校验可以被绕过。例如用 Postman 可以直接调接口。所以前端校验只是为了体验，后端校验才是真正的安全边界。

### 为什么删除活动用逻辑删除？

删除后公开入口要立刻失效，但报名、签到、操作日志不能丢，所以需要保留数据，只标记 `deleted = 1`。

---

## 十二、常见问题排查

### 1. 后端启动失败：数据库连接被拒绝

检查：

- MySQL 是否启动；
- 项目根目录是否有 `.env`（没有就从 `.env.example` 复制一份）；
- `.env` 里 `DB_URL`、`DB_USERNAME`、`DB_PASSWORD` 是否正确，且启动前已加载环境变量（用一键脚本则无需手动加载）；
- 是否已经执行 `schema.sql` 和 `data.sql`；
- 数据库名是否是 `activity_system`。

### 2. 前端能打开，但接口 404 / 网络错误

检查：

- 后端是否在 `.env` 的 `SERVER_PORT` 端口运行（默认 8080；本机当前为 8081）；
- 该端口是否被其他软件占用，例如 Steam 的远程调试会监听 8080，导致后端起不来；
- `vite.config.js` 代理目标 `VITE_API_TARGET` 是否与 `SERVER_PORT` 一致；
- 如果设置了 `VITE_API_BASE_URL`，地址是否写对；
- 浏览器直接访问 `http://localhost:<SERVER_PORT>/api/public/colleges`，能返回 JSON 说明后端正常。

### 3. 登录一直 401

检查：

- 账号密码是否为 `admin / admin123`；
- 浏览器 localStorage 里是否有旧 token；
- token 是否过期，退出后重新登录；
- 后端 `JWT_SECRET` 是否和签发时一致。

### 4. 手机扫码打不开页面

开发时不要用 `localhost` 访问。要用电脑局域网 IP：

```text
http://192.168.x.x:5173
```

`vite.config.js` 已配置 `host: true`，允许局域网设备访问。电脑防火墙也要放行 5173 端口。

同时后端 `public-base-url` 应设为手机能访问的前端地址，例如：

```yaml
activity:
  checkin:
    public-base-url: http://192.168.1.10:5173
```

如果手机和电脑不在同一网络（例如手机用 4G/5G 流量），需要做内网穿透，见「十三、公网演示（内网穿透，可选）」。

### 5. 签到提示“二维码已刷新”

动态二维码 30 秒有效。解决方式：

- 重新打开签到看板；
- 等页面拉到新二维码后再扫；
- 确认电脑和手机时间没有严重偏差。

### 6. 报名提示“已报名”

同一活动下，姓名或手机号任一相同都会被视为重复报名。这是业务规则，不是 bug。

### 7. 示例活动显示已结束

`data.sql` 里的示例活动时间是固定的。请新建活动并设置未来时间。

### 8. `npm run build` 失败

按顺序尝试：

```bash
node -v
npm install
npm run build
```

确认 Node.js 版本不要太老（建议 18+ 或 22）。

---

## 十三、公网演示（内网穿透，可选）

默认情况下，手机和电脑要连同一个 Wi-Fi 才能访问。如果演示时手机不在同一网络（例如手机用 4G/5G 流量），可以用 **Cloudflare 临时隧道（Quick Tunnel）** 把本机的前端服务临时映射到一个公网地址。不需要注册账号，也不需要域名。

> 临时隧道地址是公开的，拿到地址的人都能打开你的系统。只适合课堂演示，演示结束后请关闭隧道，不要用它承载真实数据。

### 方式一：一键脚本自动开启（推荐）

Windows（二选一）：

```bat
:: 带参数直接开启，跳过询问
scripts\run.bat -Tunnel
```

也可以直接双击 `scripts\run.bat`，在提示 `Start public tunnel (Cloudflare quick tunnel) for phone access? (y/N)` 后输入 `y` 回车。

macOS / Linux / Git Bash：

```bash
./scripts/run.sh --tunnel      # 直接开启
./scripts/run.sh               # 运行时也会询问一次 [y/N]
```

脚本会自动完成：

1. 检查 `cloudflared`：Windows 缺失时用 winget 自动安装（会弹 UAC，请允许）；macOS 上有 Homebrew 时自动 `brew install cloudflared`；Linux 请按「方式二」第 2 步手动安装。
2. 启动隧道，把公网地址打印在启动窗口，同时写入项目根目录的 `.tunnel.log`；隧道日志显示在单独的 `ActivitySystem-Tunnel` 窗口里。
3. **只对本次运行**把 `PUBLIC_BASE_URL` 覆盖成隧道地址，再启动后端，所以二维码 / 分享链接直接指向公网地址——**不用改 `.env`，也不用重启后端**。
4. 关闭 `ActivitySystem-Tunnel` 窗口（macOS / Linux 按 Ctrl+C）即断开隧道；`.env` 始终保持原来的本地地址。

> 隧道只暴露前端 5173；前端的 `/api` 请求由 Vite 代理转发到后端，后端不用单独暴露。

### 方式二：手动开启（不用一键脚本，或 Linux 未安装 cloudflared 时）

按下面步骤手动启动隧道后，需要把 `PUBLIC_BASE_URL` 改成临时域名并**重启后端**；演示结束再改回本地地址。

### 1. 前提：先把本地服务跑起来

按「五、第一次运行」把后端（端口见 `.env` 的 `SERVER_PORT`，默认 8080）和前端（5173）都启动。隧道只需要暴露前端 **5173** 一个端口，因为前端的 `/api` 请求会由 Vite 代理转发到后端，后端不用单独暴露。

### 2. 安装 cloudflared

Windows（PowerShell）：

```powershell
winget install --id Cloudflare.cloudflared
```

也可以到 Cloudflare 官方仓库下载 `cloudflared-windows-amd64.exe`，改名为 `cloudflared.exe` 后放到 PATH 中的目录。

macOS：

```bash
brew install cloudflared
```

Linux：按 Cloudflare 官方文档安装对应发行版的包。

安装完成后确认：

```bash
cloudflared --version
```

### 3. 启动隧道

保持后端、前端都在运行，另开一个终端执行：

```bash
cloudflared tunnel --url http://localhost:5173
```

日志里会出现一行类似下面的公网地址：

```text
https://random-words-1234.trycloudflare.com
```

手机不连 Wi-Fi、直接用流量打开这个地址，就能进入系统。

几点说明：

- 前端 `vite.config.js` 已配置 `allowedHosts: ['.trycloudflare.com']`。没有这行配置，Vite 会拒绝隧道域名，页面提示 `Blocked request. This host is not allowed.`；
- 每次启动隧道，域名都会变，旧地址立即失效；
- 关掉运行 `cloudflared` 的终端，隧道就断开。

### 4. 把后端链接改成隧道地址（二维码/分享链接需要）

后端的宣传页链接和签到二维码是用 `.env` 里的 `PUBLIC_BASE_URL` 拼出来的。如果这一项还是 `localhost` 或局域网 IP，手机在外网扫二维码会打不开。所以编辑项目根目录 `.env`：

```dotenv
PUBLIC_BASE_URL="https://random-words-1234.trycloudflare.com"
```

把地址换成第 3 步实际拿到的域名，然后**重启后端**。之后管理端拿到的宣传页链接、签到二维码都会指向隧道地址。演示结束记得改回本地地址并重启后端。

### 常见问题（两种方式通用）

- **cloudflared 日志出现 `quick tunnel provisioning failed with status 429`**：这是 Cloudflare 对临时隧道创建频率的限流（同一公网 IP 短时间内创建过多）。不要连续重试，频繁重试会延长限流时间；一般等待 30–60 分钟后再试，或更换网络（如手机热点）后重试。需要长期稳定地址请改用命名隧道。
- **打开隧道地址提示 `Blocked request. This host is not allowed.`**：确认 `vite.config.js` 的 `allowedHosts` 包含 `.trycloudflare.com`，并重启 `npm run dev`。
- **二维码扫出来还是局域网地址**：用「方式二」手动启动时，`.env` 的 `PUBLIC_BASE_URL` 没改或后端没重启；用「方式一」一键脚本会自动覆盖，无需手动改。
- **隧道窗口一闪而过 / 没有出现公网地址**：查看项目根目录 `.tunnel.log`；脚本在超时后会自动降级为本地启动，不会阻断前后端。
- **不想每次改地址**：临时隧道域名每次启动都变。如果经常演示，可以改用 Cloudflare 命名隧道（需要账号和域名），或 frp/ngrok 的固定域名方案。
- **想演示打包后的版本**：先 `npm run build`，再 `npm run preview`（端口 4173），然后把隧道指向 `http://localhost:4173`。`preview` 同样配置了 `allowedHosts` 和 API 代理。

---

## 十四、如果你想继续改代码

### 给活动加一个新字段

按这个顺序改：

1. `schema.sql`：加字段；
2. `Activity.java`：entity 加属性；
3. `ActivityRequest.java` / `ActivityDetail.java`：dto 加字段；
4. `ActivityService.copyFields()`：复制新字段；
5. `ActivityEditView.vue`：表单加输入框；
6. `ActivityDetailView.vue` / `ActivityListView.vue`：展示新字段。

### 新增一个接口

按这个顺序改：

1. `controller`：新增方法；
2. `service`：写业务逻辑；
3. `mapper`：如果需要查库，加 SQL；
4. `api/modules.js`：前端新增调用函数；
5. 页面调用该函数。

### 修改活动状态规则

只改 `ActivityStatus.java`。前端状态标签来自后端返回的 `statusLabel`，不要在各页面里重复写判断。

### 修改二维码有效期

改 `application.yml`：

```yaml
activity:
  checkin:
    qr-ttl-seconds: 30
```

前端签到看板会读取接口返回的 `refreshSeconds` 自动调整刷新周期。

### 修改签到窗口

改：

```yaml
activity:
  checkin:
    open-before-minutes: 30
```

表示活动开始前 30 分钟允许签到。

---

## 十五、测试与验收清单

后端单元测试：

Windows：

```powershell
cd backend
.\mvnw.cmd test
```

macOS / Linux：

```bash
cd backend
./mvnw test
```

前端构建：

```bash
cd frontend
npm run build
```

手动验收建议：

- [ ] 用 `admin / admin123` 登录成功；
- [ ] 新建一个未来时间的活动；
- [ ] 发布活动，拿到宣传页链接；
- [ ] 用手机打开宣传页并报名；
- [ ] 同一个人重复报名被拒绝；
- [ ] 管理员查看报名名单和统计；
- [ ] 打开签到看板，看到动态二维码；
- [ ] 扫码输入手机号签到成功；
- [ ] 重复签到提示“已签到”；
- [ ] 二维码过期后提示重新扫码。

---

## 十六、三人分工建议

| 角色 | 负责内容 | 主要文件 |
|---|---|---|
| 后端架构 / 组长 | 项目骨架、数据库、认证、活动模块、接口契约 | `pom.xml`、`schema.sql`、`config/`、`ActivityService.java`、`AdminActivityController.java` |
| 后端业务 | 报名、签到、日志、公开接口 | `EnrollmentService.java`、`CheckInService.java`、`PublicController.java` |
| 前端 / 文档 | 管理端页面、公开页、Axios、路由、报告 | `frontend/`、`README.md`、报告文档 |

协作顺序建议：

1. 先约定接口（`api/modules.js` + 后端 Controller）；
2. 各人在分支开发；
3. 合并后一起跑后端测试和前端构建；
4. 最后统一整理报告和答辩材料。

---

如果你是完全的新手，最重要的不是一次看懂所有类，而是先能回答这三个问题：

1. 用户点了一个按钮，前端调用了哪个接口？
2. 这个接口进到哪个 Controller，交给哪个 Service？
3. Service 最终操作了哪张表？

能顺着这三个问题读代码，就已经入门这个项目了。
